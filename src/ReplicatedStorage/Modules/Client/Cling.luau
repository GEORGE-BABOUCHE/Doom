--!strict
-- Spider-Man wall crawl: a small gravity controller. Press jump near a wall (walking into it, or just facing it) -> he hops on and crawls on
-- ALL FOURS. While crawling "down" is the surface normal: the body lies along the surface (back away from it, head toward the walk
-- direction, hands and feet planted), the move keys walk along the surface (camera-relative), and the surface switches by itself at corners:
-- inner corner (wall -> ceiling), outer corner (ceiling -> wall, over the top of a wall) and floor (he stands up and walks again). Jump again
-- to leap off. The OWNING client drives it with a LinearVelocity + AlignOrientation (same recipe as Mover/Flight) so the Humanoid's gravity
-- and mass cannot fight it; the all-fours pose is made by bending the R6 joints (Motor6D C0, swung about the torso's X axis) with a diagonal gait.
-- shortcut: client-enforced like hero flight (no stamina / time limit); a server check only matters if cheating does. R6 rig only (the game's rig).
local Status = require(script.Parent.Status)

local SPEED, LOCK, ENTRY, STAND, LEAVE = 11, 0.3, 5, 2.1, 0.2 -- STAND = root (torso centre) height above the surface while crawling: the 2-stud arms/legs reach it
local JOINTS = { "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" } -- R6 Motor6Ds, all in the Torso

local Cling = {}
Cling.__index = Cling

function Cling.new()
	return setmetatable({
		on = false, leaving = nil :: number?, push = Vector3.zero, n = Vector3.yAxis, heading = Vector3.zAxis, lock = 0, lost = 0, w = 0, phase = 0,
		lv = nil :: LinearVelocity?, ao = nil :: AlignOrientation?, base = {} :: { [string]: CFrame }, joints = {} :: { [string]: Motor6D }, vel = Vector3.zero,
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

-- Bends the joints into the all-fours pose, weight w 0..1 (arms and legs point at the surface, head looks along the walk), gait = diagonal swing.
function Cling.pose(self: any, w: number, gait: number)
	local a = math.rad(90)
	local j, b = self.joints, self.base
	local function set(name: string, ang: number)
		local m = j[name]
		if not m then return end
		-- swing the joint about the torso's X axis through its pivot (R6 joint frames are turned 90 degrees, so rotate in torso space)
		local c0 = b[name]
		m.C0 = CFrame.new(c0.Position) * CFrame.Angles(ang * w, 0, 0) * c0.Rotation
	end
	set("Neck", math.rad(70))
	set("Right Shoulder", a + gait); set("Left Shoulder", a - gait)
	set("Right Hip", a - gait); set("Left Hip", a + gait)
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
	self.joints, self.base = {}, {}
	for _, name in JOINTS do
		local m = ch:FindFirstChild(name, true)
		if m and m:IsA("Motor6D") then self.joints[name], self.base[name] = m, m.C0 end
	end
	self.on, self.leaving, self.lv, self.ao, self.n, self.lock, self.lost, self.w, self.phase = true, nil, lv, ao, n, 0, 0, 0, 0
	self.heading = proj(Vector3.yAxis, n).Unit -- the first move is up the wall
	ch:SetAttribute("Crawling", true) -- ShiftLock stays off the body while this is set
end

-- Ends it for real: removes the movers, restores the joints and the default animations. keep = a Mover owns the character now.
function Cling.finish(self: any, ch: Model, root: BasePart, hum: Humanoid, keep: boolean?)
	if not self.on then return end
	self.on, self.leaving = false, nil
	local att = (self.lv :: LinearVelocity).Attachment0
	;(self.lv :: LinearVelocity):Destroy(); (self.ao :: AlignOrientation):Destroy()
	if att then att:Destroy() end
	self.lv, self.ao = nil, nil
	for name, m in self.joints do m.C0 = self.base[name] end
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

	if self.leaving then -- blending out: turn upright, fade the pose, carry the push
		self.leaving -= dt
		self.w = math.max(self.leaving / LEAVE, 0)
		self:pose(self.w, 0)
		local hd: Vector3 = self.heading
		local flat = Vector3.new(hd.X, 0, hd.Z)
		ao.CFrame = CFrame.lookAt(Vector3.zero, if flat.Magnitude > 0.3 then flat.Unit else camFlat())
		lv.VectorVelocity = self.push
		root.AssemblyAngularVelocity = Vector3.zero
		if self.leaving <= 0 then self:finish(ch, root, hum) end
		return
	end

	local n: Vector3 = self.n
	self.w = math.min(self.w + dt / 0.2, 1) -- the pose blends in as he hops on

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
	local dist = STAND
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
			local c = cast(ch, pos + dir * (STAND * 0.6) - n * (STAND * 1.3), -dir * (STAND * 1.2))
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

	local v = move * SPEED * Status.speedMult(ch) - n * math.clamp((dist - STAND) * 12, -25, 25) -- walk + hold the standing distance
	self.vel = v
	lv.VectorVelocity = v
	local hd = proj(self.heading, n)
	hd = if hd.Magnitude > 0.05 then hd.Unit else proj(root.CFrame.UpVector, n).Unit
	self.heading = hd
	-- lying along the surface: head (up) toward the walk direction, back (+Z) away from the surface, so hands and feet point at it
	ao.CFrame = CFrame.fromMatrix(Vector3.zero, hd:Cross(n), hd, n)
	root.AssemblyAngularVelocity = Vector3.zero
	local mag = math.min(move.Magnitude, 1)
	self.phase += dt * 7 * mag
	self:pose(self.w, math.sin(self.phase) * math.rad(28) * mag)
end

return Cling
