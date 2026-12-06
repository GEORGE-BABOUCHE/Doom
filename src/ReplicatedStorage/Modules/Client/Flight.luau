--!strict
-- Client-driven flight (Doom, Iron Man): platform-stand and drive a smoothed LinearVelocity from the move keys, with climb/descend
-- and an altitude ceiling. Orientation is CONTROLLED, not physical: an AlignOrientation holds the character upright and eases its yaw
-- toward the camera heading (a smoothed shift-lock) and angular velocity is zeroed, so hitting a wall can never spin the character. The server decides WHEN flying is allowed (fuel, mode); this only moves the owning character.
local Flight = {}
Flight.__index = Flight
local LEAN = math.rad(18)

export type Params = { speed: number, vertical: number, ceiling: number, accel: number, slow: number, up: boolean, down: boolean, face: boolean }
export type Flyer = typeof(setmetatable({} :: { lv: LinearVelocity?, ao: AlignOrientation?, vel: Vector3 }, Flight))

function Flight.new(): Flyer
	return setmetatable({ lv = nil :: LinearVelocity?, ao = nil :: AlignOrientation?, vel = Vector3.zero }, Flight)
end

-- Target orientation for a flyer/hoverer: the camera's yaw, leaning into `vel` (nose down going forward, bank toward a strafe),
-- LEAN rad at `speed`. nil when the camera looks straight up/down. Also used by the Doombot hover.
function Flight.facing(vel: Vector3, speed: number): CFrame?
	local cam = workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector else Vector3.zero
	if Vector3.new(look.X, 0, look.Z).Magnitude <= 0.05 then return nil end
	local yaw = CFrame.lookAt(Vector3.zero, Vector3.new(look.X, 0, look.Z))
	local fwd, side = vel:Dot(yaw.LookVector) / speed, vel:Dot(yaw.RightVector) / speed
	return yaw * CFrame.Angles(-math.clamp(fwd, -1, 1) * LEAN, 0, -math.clamp(side, -1, 1) * LEAN)
end

function Flight.stop(self: Flyer, hum: Humanoid?)
	local lv = self.lv
	if not lv then return end -- not flying: leave PlatformStand alone (a web swing may own it)
	local att = lv.Attachment0
	lv:Destroy()
	if self.ao then self.ao:Destroy() end
	if att then att:Destroy() end
	self.lv, self.ao, self.vel = nil, nil, Vector3.zero
	if hum then hum.PlatformStand = false end
end

function Flight.step(self: Flyer, root: BasePart, hum: Humanoid, dt: number, p: Params)
	hum.PlatformStand = true
	if not self.lv then
		local att = Instance.new("Attachment")
		att.Parent = root
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0, lv.MaxForce, lv.RelativeTo = att, 1e7, Enum.ActuatorRelativeTo.World
		lv.Parent = root
		self.lv = lv
		local ao = Instance.new("AlignOrientation")
		ao.Mode, ao.Attachment0, ao.RigidityEnabled, ao.MaxTorque, ao.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, att, false, 1e7, 200
		ao.Parent = root
		self.ao = ao
	end
	local ao = self.ao
	if ao then
		ao.Enabled = p.face
		local target = if p.face then Flight.facing(self.vel, p.speed) else nil
		if target then
			ao.CFrame = target
			root.AssemblyAngularVelocity = Vector3.zero -- a collision must not leave the character spinning
		end
	end
	local move = hum.MoveDirection * p.speed * p.slow
	local vy = (if p.up or hum.Jump then p.vertical else 0) - (if p.down then p.vertical else 0) -- hum.Jump = the touch jump button
	if root.Position.Y >= p.ceiling and vy > 0 then vy = 0 end -- invisible ceiling
	self.vel = self.vel:Lerp(Vector3.new(move.X, vy * p.slow, move.Z), 1 - math.exp(-p.accel * dt)) -- smooth accel/decel
	if self.lv then self.lv.VectorVelocity = self.vel end
end

return Flight
