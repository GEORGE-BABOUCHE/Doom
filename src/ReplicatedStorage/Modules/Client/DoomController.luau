--!strict
-- Doom input + movement feel. The server owns fuel, mode, cooldowns and damage; this client drives its own character
-- (Overdrive speed comes from WalkSpeed set by the server; Flight is a smoothed velocity we apply) and shows X-ray.
--  * Overdrive: hold Run on the ground.
--  * Flight: DOUBLE-TAP JUMP (UserInputService.JumpRequest fires for Space, the gamepad jump button and the touch jump
--    button alike). Hold jump (or UP) to climb, DOWN to descend, otherwise hover. Double-tap again to land.
--  * While the Laser is on, Doom moves slowly (server) and turns his body at the beam's turn rate.
-- Overdrive/Flight smash voxels on the server; here we switch collision off on nearby voxels so Doom does not stop
-- against a wall the server has not removed yet.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Aim = require(script.Parent.Aim)
local Inputs = require(script.Parent.Inputs)

local D = Config.Doom
local player = Players.LocalPlayer
local DoomController = {}

local function me(): (Model?, BasePart?, Humanoid?)
	local ch = player.Character
	return ch, ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?, ch and ch:FindFirstChildOfClass("Humanoid")
end

local function grounded(ch: Model, root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ch }
	return workspace:Raycast(root.Position, Vector3.new(0, -(ch:GetExtentsSize().Y / 2 + 2), 0), params) ~= nil
end

function DoomController.Start()
	local actions = Inputs.Start()

	local function ability(id: string)
		local ch, root = me()
		local d = ch and root and Aim.dir(ch, root)
		if d then NetWorkEvents.Doom.UseAbility:FireServer(id, d) end
	end
	actions.DoomLaser.Pressed:Connect(function() ability("Laser") end)
	actions.DoomBlast.Pressed:Connect(function() ability("Blast") end)
	actions.DoomChains.Pressed:Connect(function() ability("Chains") end)
	actions.DoomShield.Pressed:Connect(function() ability("Shield") end)
	actions.DoomXRay.Pressed:Connect(function() ability("XRay") end)
	actions.DoomOverload.Pressed:Connect(function() ability("Overload") end)

	-- Overdrive: hold Run on the ground (server re-checks fuel and ground); release to stop.
	local sentOverdrive = false
	actions.DoomRun.Released:Connect(function()
		if sentOverdrive then NetWorkEvents.Doom.Move:FireServer("Walk") end
		sentOverdrive = false
	end)

	-- Flight: double tap of the platform's jump.
	local lastJump = -1
	UserInputService.JumpRequest:Connect(function()
		local ch = player.Character
		if player:GetAttribute("Role") ~= "Doom" or not ch or (ch:GetAttribute("Hp") or 1) <= 0 then return end
		local t = os.clock()
		if t - lastJump < D.Flight.DoubleTapSeconds and t - lastJump > 0.05 then
			lastJump = -1
			NetWorkEvents.Doom.Move:FireServer(if ch:GetAttribute("Mode") == "Flight" then "Walk" else "Flight")
		else
			lastJump = t
		end
	end)

	local flightLv: LinearVelocity? = nil
	local flightVel = Vector3.zero
	local softened: { [BasePart]: boolean } = {}
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	local punchAcc, aimAcc = 0, 0
	local laserAlign: AlignOrientation? = nil
	local laserLook: Vector3? = nil

	local function restoreCollision(keep: { [BasePart]: boolean }?)
		for part in softened do
			if not keep or not keep[part] then
				if part.Parent then part.CanCollide = true end
				softened[part] = nil
			end
		end
	end

	local function stopFlight(hum: Humanoid?)
		if flightLv then
			local att = flightLv.Attachment0
			flightLv:Destroy()
			if att then att:Destroy() end
			flightLv = nil
		end
		flightVel = Vector3.zero
		if hum then hum.PlatformStand = false end
	end

	RunService.Heartbeat:Connect(function(dt: number)
		local ch, root, hum = me()
		if not (ch and root and hum) then return end
		local isDoom = player:GetAttribute("Role") == "Doom"
		local mode = if isDoom then (ch:GetAttribute("Mode") or "Walk") else "Walk"
		local alive = (ch:GetAttribute("Hp") or 1) > 0
		local laserOn = isDoom and (ch:GetAttribute("LaserUntil") or 0) > workspace:GetServerTimeNow()

		-- hold-to-Overdrive request
		if isDoom and alive and actions.DoomRun:GetState() and not sentOverdrive and mode == "Walk" and not laserOn and grounded(ch, root) then
			sentOverdrive = true
			NetWorkEvents.Doom.Move:FireServer("Overdrive")
		end

		-- Laser: turn the body toward the beam at the beam's own turn rate. Setting the root CFrame does not stick on a walking
		-- humanoid, so an AlignOrientation holds a rate-limited heading instead.
		local beam = ch:GetAttribute("LaserDir")
		if laserOn and typeof(beam) == "Vector3" and mode ~= "Flight" then
			hum.AutoRotate = false
			local want = Vector3.new(beam.X, 0, beam.Z)
			if want.Magnitude > 1e-3 then
				want = want.Unit
				if not laserLook then
					local l = root.CFrame.LookVector
					laserLook = Vector3.new(l.X, 0, l.Z).Unit
				end
				local look = laserLook :: Vector3
				local ang = math.acos(math.clamp(look:Dot(want), -1, 1))
				local step = math.rad(D.Laser.TurnDegPerSec) * dt
				laserLook = if ang <= step then want else look:Lerp(want, step / ang).Unit
				if not laserAlign then
					local att = Instance.new("Attachment")
					att.Parent = root
					local ao = Instance.new("AlignOrientation")
					ao.Mode, ao.Attachment0, ao.RigidityEnabled, ao.MaxTorque, ao.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, att, false, 1e10, 60
					ao.Parent = root
					laserAlign = ao
				end
				if laserAlign then laserAlign.CFrame = CFrame.lookAt(Vector3.zero, laserLook :: Vector3) end
			end
		elseif laserAlign or laserLook then
			if laserAlign then
				local att = laserAlign.Attachment0
				laserAlign:Destroy()
				if att then att:Destroy() end
			end
			laserAlign, laserLook = nil, nil
			hum.AutoRotate = true
		end

		-- Flight: platform-stand and drive a smoothed velocity (camera-relative move keys, UP/jump climbs, DOWN descends)
		if mode == "Flight" and alive then
			hum.PlatformStand = true
			if not flightLv then
				local att = Instance.new("Attachment")
				att.Parent = root
				local lv = Instance.new("LinearVelocity")
				lv.Attachment0, lv.MaxForce, lv.RelativeTo = att, 1e7, Enum.ActuatorRelativeTo.World
				lv.Parent = root
				flightLv = lv
			end
			local slow = if laserOn then D.Laser.MoveMult else 1
			local move = hum.MoveDirection * D.Flight.Speed * slow
			local up = actions.DoomAscend:GetState() or hum.Jump -- hum.Jump = the touch jump button
			local vy = (if up then D.Flight.Vertical else 0) - (if actions.DoomDescend:GetState() then D.Flight.Vertical else 0)
			if root.Position.Y >= D.Flight.Ceiling and vy > 0 then vy = 0 end -- invisible ceiling
			flightVel = flightVel:Lerp(Vector3.new(move.X, vy * slow, move.Z), 1 - math.exp(-D.Flight.Accel * dt)) -- smooth accel/decel
			if flightLv then flightLv.VectorVelocity = flightVel end
			if not laserOn and move.Magnitude > 1 then root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(move.X, 0, move.Z)) end
		elseif flightLv then
			stopFlight(hum)
		end

		-- smash-through: soften collision of voxels around/ahead of Doom while Overdrive/Flight
		if mode ~= "Walk" then
			local folder = workspace:FindFirstChild("Voxels")
			if folder then
				overlap.FilterDescendantsInstances = { folder }
				local ahead = root.Position + root.AssemblyLinearVelocity * 0.15
				local now: { [BasePart]: boolean } = {}
				for _, part in workspace:GetPartBoundsInRadius(ahead, D.Overdrive.DestroyRadius + 6, overlap) do
					if part.CanCollide then part.CanCollide = false end
					softened[part], now[part] = true, true
				end
				restoreCollision(now)
			end
		elseif next(softened) then
			restoreCollision(nil)
		end

		-- punch (hold)
		punchAcc += dt
		aimAcc += dt
		if isDoom and alive and actions.DoomPunch:GetState() then
			if punchAcc >= D.Punch.Swing then
				punchAcc = 0
				local d = Aim.dir(ch, root)
				if d then NetWorkEvents.Doom.Punch:FireServer(d) end
			end
		else
			punchAcc = math.min(punchAcc, D.Punch.Swing)
		end
		-- steer the Laser while it is on
		if laserOn and aimAcc >= 0.06 then
			aimAcc = 0
			local d = Aim.dir(ch, root)
			if d then NetWorkEvents.Doom.Aim:FireServer(d) end
		end

		-- X-ray: highlight survivors through walls (local only, only for Doom)
		local xray = isDoom and (ch:GetAttribute("XRayUntil") or 0) > workspace:GetServerTimeNow()
		for _, m in CollectionService:GetTagged("SurvivorUnit") do
			local h = m:FindFirstChild("XRayHighlight")
			if xray and not h then
				local hl = Instance.new("Highlight")
				hl.Name, hl.DepthMode, hl.FillColor, hl.OutlineColor = "XRayHighlight", Enum.HighlightDepthMode.AlwaysOnTop, Color3.fromRGB(255, 60, 60), Color3.new(1, 1, 1)
				hl.Parent = m
			elseif not xray and h then
				h:Destroy()
			end
		end
	end)
end

return DoomController
