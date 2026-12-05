--!strict
-- Scripted movement for abilities (dashes, leaps, zips, grapple, thrust flight). The OWNING client takes the character over for the
-- duration so nothing fights it: the Humanoid controller is switched off (PlatformStand), and a LinearVelocity with unlimited force holds
-- the velocity the ability wants (mass, friction and gravity do not matter), while an AlignOrientation keeps the body upright and turned
-- the way it travels. When it ends, the character keeps a share of the speed (`carry`) and the Humanoid takes over again.
-- Kinds (the server picks one through ctx.burst / ctx.dash / ctx.fly / ctx.ballistic / grapple attrs, see HeroController):
--   vel       fixed velocity (lunge, zip), eases out at the end
--   dash      instant top speed along the move/look direction, quick fall-off (Heroes Battlegrounds / Deepwoken feel)
--   fly       steerable thrust toward the camera heading with a launch surge (Hammer Flight)
--   ballistic our own gravity: launch velocity held for `hold`, then falling; lands on the first ground it meets (Gamma Leap)
--   grapple   straight to a point at a fixed speed
local Rig = require(game:GetService("ReplicatedStorage").Modules.Shared.Rig)
local Mover = {}

type Spec = any
type Run = { lv: LinearVelocity, ao: AlignOrientation, att: Attachment, root: BasePart, hum: Humanoid, spec: Spec, t: number, v: Vector3, dir: Vector3, cam: Camera? }
local current: Run? = nil

function Mover.isActive(): boolean return current ~= nil end

function Mover.stop()
	local r = current
	if not r then return end
	current = nil
	local exit = r.v * r.spec.carry
	r.lv:Destroy(); r.ao:Destroy(); r.att:Destroy()
	if r.root.Parent then
		r.root.AssemblyAngularVelocity = Vector3.zero
		r.root.AssemblyLinearVelocity = exit
	end
	if r.hum.Parent then
		r.hum.PlatformStand = false
		r.hum:ChangeState(Enum.HumanoidStateType.Freefall) -- the Humanoid takes over again, in the air so it does not snap to the floor
	end
end

local function steerToward(from: Vector3, to: Vector3, maxAngle: number): Vector3
	local d = math.clamp(from:Dot(to), -1, 1)
	local ang = math.acos(d)
	if ang <= maxAngle or ang < 1e-3 then return to end
	return from:Lerp(to, maxAngle / ang).Unit
end

-- Speed shape over the run: surge at the start, fall-off at the end.
local function shape(kind: string, t: number, secs: number): number
	local f = math.clamp(t / secs, 0, 1)
	if kind == "dash" then return math.max(1 - f * f * 0.85, 0.15) end -- instant full speed, hard brake at the end
	if kind == "fly" then return 1 + 0.5 * math.max(0, 1 - t / 0.35) end -- launch surge, then cruise
	if kind == "vel" then return if f > 0.8 then 1 - (f - 0.8) * 2 else 1 end
	return 1
end

local function step(dt: number)
	local r = current
	if not r then return end
	local root, hum, spec = r.root, r.hum, r.spec
	if not root.Parent or hum.Health <= 0 then return Mover.stop() end
	r.t += dt
	local v: Vector3
	if spec.kind == "vel" then
		v = spec.vel * shape("vel", r.t, spec.secs)
	elseif spec.kind == "dash" then
		v = r.dir * spec.speed * shape("dash", r.t, spec.secs)
	elseif spec.kind == "fly" then
		local cam = workspace.CurrentCamera
		if cam then r.dir = steerToward(r.dir, cam.CFrame.LookVector, 3.2 * dt) end -- the camera steers, but only so fast: controlled, not twitchy
		v = r.dir * spec.speed * shape("fly", r.t, spec.secs)
	elseif spec.kind == "ballistic" then
		local vy = r.v.Y
		if r.t > (spec.hold or 0.1) then vy -= workspace.Gravity * dt end
		v = Vector3.new(spec.vel.X, if r.t <= (spec.hold or 0.1) then spec.vel.Y else vy, spec.vel.Z)
		if r.t > (spec.hold or 0.1) + 0.05 and v.Y <= 0 then -- falling: landed when the ground is within the body's height
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { root.Parent :: Instance }
			local reach = Rig.standHeight(hum, root) + 0.4 - v.Y * dt
			if workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), params) then v = Vector3.new(v.X, 0, v.Z); r.t = spec.secs end
		end
	else -- grapple
		local to = (spec.target :: Vector3) - root.Position
		if to.Magnitude < 4 then r.t = spec.secs; v = Vector3.zero else v = to.Unit * spec.speed end
	end
	r.v = v
	r.lv.VectorVelocity = v
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude > 1 then r.ao.CFrame = CFrame.lookAt(Vector3.zero, flat) end
	if r.t >= spec.secs then Mover.stop() end
end

game:GetService("RunService").Heartbeat:Connect(step)

-- Starts (replacing any run). spec fields by kind: vel -> vel; dash -> speed (+ dir: world direction); fly -> speed; ballistic -> vel, hold;
-- grapple -> target, speed. secs = max duration; carry = share of the last velocity kept when it ends.
function Mover.start(ch: Model, spec: Spec)
	Mover.stop()
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 then return end
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0, lv.MaxForce, lv.RelativeTo, lv.VectorVelocity = att, math.huge, Enum.ActuatorRelativeTo.World, root.AssemblyLinearVelocity
	lv.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode, ao.Attachment0, ao.RigidityEnabled, ao.MaxTorque, ao.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, att, false, math.huge, 200
	ao.CFrame = root.CFrame.Rotation
	ao.Parent = root
	hum.PlatformStand = true
	local cam = workspace.CurrentCamera
	local dir = spec.dir or (if cam then cam.CFrame.LookVector else root.CFrame.LookVector)
	current = { lv = lv, ao = ao, att = att, root = root, hum = hum, spec = spec, t = 0, v = root.AssemblyLinearVelocity, dir = dir, cam = cam }
end

return Mover
