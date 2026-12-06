--!strict
-- Spider-Man wall crawl: a small gravity controller. Press jump near a wall (walking into it, or just facing it) -> he hops on and lies
-- PRONE on it. While crawling "down" is the surface normal: the body lies flat along the surface (chest on it, back away from it, head
-- toward the walk direction), the move keys walk along the surface (camera-relative), and the surface switches by itself at corners:
-- inner corner (wall -> ceiling), outer corner (ceiling -> wall, over the top of a wall) and floor (he stands up and walks again). Jump again
-- to leap off. The OWNING client drives it with a LinearVelocity + AlignOrientation (same recipe as Mover/Flight) so the Humanoid's gravity
-- and mass cannot fight it. The pose (WallIdle / WallCrawl clips + hands and feet planted on the wall, stepping in diagonal pairs) is
-- CharacterAnim's, so every client sees it from the replicated body orientation; the local Crawling attribute only marks it here.
-- shortcut: client-enforced like hero flight (no stamina / time limit); a server check only matters if cheating does. R6 rig only (the game's rig).
local Status = require(script.Parent.Status)

-- STAND = reach of the surface probes from the root; HOLD = how far the root (torso centre) stays off the surface: prone, the chest 0.2
-- studs from it (the torso is 1 stud deep)
local SPEED, LOCK, ENTRY, STAND, HOLD, LEAVE = 11, 0.3, 5, 2.1, 0.72, 0.2

local Cling = {}
Cling.__index = Cling

function Cling.new()
	return setmetatable({
		on = false, leaving = nil :: number?, push = Vector3.zero, n = Vector3.yAxis, heading = Vector3.zAxis, lock = 0, lost = 0,
		lv = nil :: LinearVelocity?, ao = nil :: AlignOrientation?, vel = Vector3.zero,
	}, Cling)
end

-- Ray that ignores every character (players, bots, dummies) and non-solid parts.
local function cast(ch: Model, from: Vector3, vec: Vector3): RaycastResult?
	local ignore: { Instance } = { ch }
	for _ = 1, 4 do
		local p = RaycastParams.new()
		p.FilterDescendantsInstances, p.RespectCanCollide = ignore, true
		local hit = workspace:Raycast(from, vec, p)
		if not hit then return nil end
		local m = hit.Instance:FindFirstAncestorOfClass("Model")
		if m and m:FindFirstChildOfClass("Humanoid") then table.insert(ignore, m) else return hit end
	end
	return nil
end

local function proj(v: Vector3, n: Vector3): Vector3 return v - n * v:Dot(n) end

local function camFlat(): Vector3
	local cam = workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector else Vector3.zAxis
	local f = Vector3.new(look.X, 0, look.Z)
	return if f.Magnitude > 0.05 then f.Unit else Vector3.zAxis
end

function Cling.start(self: any, ch: Model, root: BasePart, hum: Humanoid, n: Vector3)
	if self.on then return end
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0, lv.MaxForce, lv.RelativeTo, lv.VectorVelocity = att, math.huge, Enum.ActuatorRelativeTo.World, root.AssemblyLinearVelocity
	lv.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode, ao.Attachment0, ao.RigidityEnabled, ao.MaxTorque, ao.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, att, false, math.huge, 22
	ao.CFrame = root.CFrame.Rotation
	ao.Parent = root
	hum.PlatformStand = true
	-- our pose, not the default animations'
	local animate = ch:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then animate.Enabled = false end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then for _, t in animator:GetPlayingAnimationTracks() do t:Stop(0.1) end end
	self.on, self.leaving, self.lv, self.ao, self.n, self.lock, self.lost = true, nil, lv, ao, n, 0, 0
	self.heading = proj(Vector3.yAxis, n).Unit -- the first move is up the wall
	ch:SetAttribute("Crawling", true) -- ShiftLock stays off the body while this is set
end

-- Ends it for real: removes the movers, gives the default animations back. keep = a Mover owns the character now.
function Cling.finish(self: any, ch: Model, root: BasePart, hum: Humanoid, keep: boolean?)
	if not self.on then return end
	self.on, self.leaving = false, nil
	local att = (self.lv :: LinearVelocity).Attachment0
	;(self.lv :: LinearVelocity):Destroy(); (self.ao :: AlignOrientation):Destroy()
	if att then att:Destroy() end
	self.lv, self.ao = nil, nil
	local animate = ch:FindFirstChild("Animate")
	if animate and animate:IsA("LocalScript") then animate.Enabled = true end
	ch:SetAttribute("Crawling", nil)
	if keep then return end
	root.AssemblyAngularVelocity = Vector3.zero
	root.AssemblyLinearVelocity = self.push
	hum.PlatformStand = false
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
end

-- Gets off: a short blend back to upright (pose fades out, body turns upright) so it never snaps. push = launch velocity.
function Cling.stop(self: any, ch: Model, root: BasePart, hum: Humanoid, push: Vector3?, keep: boolean?)
	if not self.on then return end
	if keep or hum.Health <= 0 then self.push = Vector3.zero; self:finish(ch, root, hum, keep) return end
	if self.leaving then return end
	self.leaving, self.push = LEAVE, push or (self.vel :: Vector3) * 0.5
end

-- Jump pressed: leap off if crawling, else hop onto the wall in front of us (move direction, else where the camera looks).
function Cling.jump(self: any, ch: Model, root: BasePart, hum: Humanoid)
	if self.on then self:stop(ch, root, hum, (self.n :: Vector3) * 38 + Vector3.yAxis * 14) return end
	local md = hum.MoveDirection
	local dirs = if md.Magnitude > 0.1 then { md.Unit, camFlat() } else { camFlat() }
	for _, d in dirs do
		local hit = cast(ch, root.Position, d * ENTRY)
		if hit and math.abs(hit.Normal.Y) < 0.3 and d:Dot(-hit.Normal) > 0.3 then self:start(ch, root, hum, hit.Normal) return end
	end
end

function Cling.step(self: any, ch: Model, root: BasePart, hum: Humanoid, dt: number)
	if not self.on then return end
	if hum.Health <= 0 then self:stop(ch, root, hum) return end
	local lv, ao = self.lv :: LinearVelocity, self.ao :: AlignOrientation

	if self.leaving then -- blending out: turn upright (CharacterAnim fades the pose as the body rights itself), carry the push
		self.leaving -= dt
		local hd: Vector3 = self.heading
		local flat = Vector3.new(hd.X, 0, hd.Z)
		ao.CFrame = CFrame.lookAt(Vector3.zero, if flat.Magnitude > 0.3 then flat.Unit else camFlat())
		lv.VectorVelocity = self.push
		root.AssemblyAngularVelocity = Vector3.zero
		if self.leaving <= 0 then self:finish(ch, root, hum) end
		return
	end

	local n: Vector3 = self.n

	-- input -> a direction on the surface plane: W goes where the CAMERA looks, flattened onto the surface (A/D = camera right, S = back).
	-- Where the camera looks straight at the surface (nothing to flatten) its up vector takes over, so W climbs. Right after a corner the old
	-- heading is carried for LOCK s (the camera's meaning of "forward" just changed), so the turn cannot flip-flop.
	local md = hum.MoveDirection
	self.lock = math.max(self.lock - dt, 0)
	local move = Vector3.zero
	if md.Magnitude > 0.1 then
		local c = workspace.CurrentCamera
		if self.lock > 0 or not c then move = self.heading
		else
			local cf = c.CFrame
			local fl = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			fl = if fl.Magnitude > 0.05 then fl.Unit else Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z).Unit -- looking straight up/down
			local mz, mx = md:Dot(fl), md:Dot(fl:Cross(Vector3.yAxis)) -- the raw keys: W = +mz, D = +mx
			local pl, pu, pr = proj(cf.LookVector, n), proj(cf.UpVector, n), proj(cf.RightVector, n)
			local f = pl + pu * (1 - math.min(pl.Magnitude, 1))
			move = (if f.Magnitude > 1e-3 then f.Unit else f) * mz + pr * mx -- full speed whatever the camera pitch
			if move.Magnitude > 1 then move = move.Unit end
		end
		if move.Magnitude > 0.05 then self.heading = move.Unit end
	end

	-- surface: wall ahead, surface under us, or the surface ended
	local pos = root.Position
	local dir = if move.Magnitude > 0.05 then move.Unit else nil
	local newN: Vector3? = nil
	local dist = HOLD
	local found = false
	if dir then
		local h = cast(ch, pos, dir * (STAND + 1.2)) -- the head reaches the next surface before the hips do
		if h and h.Normal:Dot(n) < 0.6 then newN, found = h.Normal, true end -- inner corner
	end
	if not found then
		local h = cast(ch, pos, -n * (STAND + 2))
		if h then
			found = true
			if h.Normal:Dot(n) > 0.6 then n, dist = h.Normal, h.Distance else newN = h.Normal end
		elseif dir then -- under us is empty: look for the face we just walked off (outer corner)
			local c = cast(ch, pos + dir * (STAND * 0.6) - n * (HOLD + 0.63), -dir * (STAND * 1.2))
			if c and c.Normal:Dot(n) < 0.6 then newN, found = c.Normal, true end
		end
	end
	if newN then
		local old = n
		local axis = old:Cross(newN)
		if axis.Magnitude > 1e-3 then self.heading = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(old:Dot(newN), -1, 1))) * self.heading end
		n, self.lock = newN, LOCK
		if n.Y > 0.85 then self.n = n; self:stop(ch, root, hum) return end -- reached a floor: stand up and walk again
	end
	self.n = n
	self.lost = if found then 0 else self.lost + dt
	if self.lost > 0.3 then self:stop(ch, root, hum) return end -- nothing to hold on to

	local v = move * SPEED * Status.speedMult(ch) - n * math.clamp((dist - HOLD) * 12, -25, 25) -- walk + hold the prone distance
	self.vel = v
	lv.VectorVelocity = v
	local hd = proj(self.heading, n)
	hd = if hd.Magnitude > 0.05 then hd.Unit else proj(root.CFrame.UpVector, n).Unit
	self.heading = hd
	-- lying flat on the surface: head (up) toward the walk direction, back (+Z) away from the surface, chest on it
	ao.CFrame = CFrame.fromMatrix(Vector3.zero, hd:Cross(n), hd, n)
	root.AssemblyAngularVelocity = Vector3.zero
end

return Cling
