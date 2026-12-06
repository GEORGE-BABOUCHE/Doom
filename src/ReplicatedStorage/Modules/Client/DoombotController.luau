--!strict
-- Doombot input -> intents (hold Shoot, Dash, X-ray, hold Heal) plus the client-side movement: Dash (a short burst the server
-- authorises through DashSeq) and Hover (double-tap jump): a float 1-3 studs above whatever floor is below, measured with a
-- raycast every frame so it follows stairs, ramps and holes. The server owns cooldowns, damage and healing.
-- shortcut: hover height is enforced on the client only (no server check of the Doombot's altitude); add a server sanity check later.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Aim = require(script.Parent.Aim)
local Rig = require(ReplicatedStorage.Modules.Shared.Rig)
local Inputs = require(script.Parent.Inputs)
local Mover = require(script.Parent.Mover)
local Flight = require(script.Parent.Flight)

local K = Config.Doombot
local player = Players.LocalPlayer
local DoombotController = {}
local SHOT_INTERVAL = 0.1 -- how often a held Shoot asks the server (the server's Gun.Cooldown decides which asks fire)

function DoombotController.Start()
	local actions = Inputs.Start()
	local function send(id: string)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local d = ch and root and Aim.dir(ch, root, 1.5) -- shots fire from chest height
		NetWorkEvents.Doombot.Use:FireServer(id, d or Vector3.zAxis)
	end
	actions.BotXRay.Pressed:Connect(function() send("XRay") end)
	actions.BotHeal.Pressed:Connect(function() send("Heal") end)
	actions.BotHeal.Released:Connect(function() send("HealStop") end)
	local predictedAt, dashReadyAt = -10, 0 -- lag hiding: the dash starts on the press when the cooldown is ready; the server's DashSeq for it is skipped
	local startDash: (Model, BasePart, Humanoid) -> () -- defined below, next to the hover state it shares
	actions.BotDash.Pressed:Connect(function()
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if ch and root and hum and player:GetAttribute("Role") == "Doombot" and (ch:GetAttribute("Hp") or 1) > 0 and workspace:GetAttribute("Phase") == "Combat"
			and (ch:GetAttribute("CdDash") :: number? or 0) <= workspace:GetServerTimeNow() and not ch:GetAttribute("Rooted")
			and not ch:GetAttribute("RagdollUntil") and os.clock() >= dashReadyAt then -- own cooldown from the press: CdDash only updates a round trip later
			predictedAt, dashReadyAt = os.clock(), os.clock() + K.Dash.Cooldown
			startDash(ch, root, hum)
		end
		send("Dash")
	end)

	-- Hover: double-tap of the platform's jump toggles it (same gesture as Doom's flight).
	local hovering, lastJump = false, -1
	UserInputService.JumpRequest:Connect(function()
		local ch = player.Character
		if player:GetAttribute("Role") ~= "Doombot" or not ch or (ch:GetAttribute("Hp") or 1) <= 0 then return end
		local t = os.clock()
		if t - lastJump < 0.3 and t - lastJump > 0.05 then lastJump, hovering = -1, not hovering else lastJump = t end
	end)

	local lv: LinearVelocity? = nil
	local ao: AlignOrientation? = nil
	local hvel = Vector3.zero -- smoothed horizontal hover velocity (the dash is added on top, unsmoothed)
	local lastChar: Model? = nil
	local shotAcc, lastDash, dashUntil, dashDir = 0, 0, 0, Vector3.zero

	local function stopHover(hum: Humanoid?)
		if lv then
			local att = lv.Attachment0
			lv:Destroy()
			if ao then ao:Destroy() end
			if att then att:Destroy() end
			lv, ao, hvel = nil, nil, Vector3.zero
		end
		if hum then hum.PlatformStand = false end
	end

	startDash = function(ch: Model, root: BasePart, hum: Humanoid)
		local move = hum.MoveDirection
		local cam = workspace.CurrentCamera
		local look = if cam then Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) else root.CFrame.LookVector
		dashDir = (if move.Magnitude > 0.1 then move else look).Unit
		dashUntil = os.clock() + K.Dash.Seconds
		if not hovering then -- on the ground the dash is a scripted move (Client/Mover): nothing fights it; hovering adds it to the hover velocity
			Mover.start(ch, { kind = "dash", secs = K.Dash.Seconds, speed = K.Dash.Speed, dir = dashDir, carry = 0.3, vel = Vector3.zero })
		end
	end

	RunService.Heartbeat:Connect(function(dt: number)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if ch ~= lastChar then lastChar, hovering, lv = ch, false, nil end -- a new body starts on the ground
		if not (ch and root and hum) then return end
		local isBot = player:GetAttribute("Role") == "Doombot" and (ch:GetAttribute("Hp") or 1) > 0
		if not isBot then
			if lv then stopHover(hum) end
			hovering = false
			return
		end

		-- hold to shoot
		shotAcc += dt
		if shotAcc >= SHOT_INTERVAL and actions.BotShoot:GetState() then
			shotAcc = 0
			send("Shoot")
		end

		-- dash: a new DashSeq from the server = burst in the move direction (or where the camera faces), unless we predicted it
		local seq = ch:GetAttribute("DashSeq")
		if typeof(seq) == "number" and seq ~= lastDash then
			lastDash = seq
			if os.clock() - predictedAt < 1.5 then predictedAt = -10 else startDash(ch, root, hum) end
		end
		local dashing = os.clock() < dashUntil
		local dashVel = if dashing then dashDir * K.Dash.Speed else Vector3.zero

		if hovering then
			hum.PlatformStand = true
			if not lv then
				local att = Instance.new("Attachment")
				att.Parent = root
				local v = Instance.new("LinearVelocity")
				v.Attachment0, v.MaxForce, v.RelativeTo = att, 1e7, Enum.ActuatorRelativeTo.World
				v.Parent = root
				lv = v
				local o = Instance.new("AlignOrientation") -- same controlled orientation as Flight: upright, camera yaw, lean
				o.Mode, o.Attachment0, o.RigidityEnabled, o.MaxTorque, o.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, att, false, 1e7, 200
				o.Parent = root
				ao = o
			end
			-- height above the floor right below us: 2 by default, jump held = max, Ctrl held = min
			local height = K.Hover.Height
			if hum.Jump then height = K.Hover.MaxHeight elseif actions.BotDown:GetState() then height = K.Hover.MinHeight end -- hum.Jump = Space, pad A or touch jump held
			local params = RaycastParams.new()
			local debris = workspace:FindFirstChild("VoxelDebris")
			params.FilterDescendantsInstances = if debris then { ch, debris } else { ch }
			local floor = workspace:Raycast(root.Position, Vector3.new(0, -40, 0), params)
			local vy = 0
			if floor then
				local target = floor.Position.Y + Rig.standHeight(hum, root) + height -- root height that puts the feet `height` above the floor
				vy = math.clamp((target - root.Position.Y) * 8, -25, 25)
			end
			hvel = hvel:Lerp(hum.MoveDirection * K.Hover.Speed, 1 - math.exp(-K.Hover.Accel * dt)) -- smooth accel/decel like Flight
			local h = hvel + dashVel
			if lv then lv.VectorVelocity = Vector3.new(h.X, vy, h.Z) end
			local target = Flight.facing(h, K.Hover.Speed)
			if ao and target then
				ao.CFrame = target
				root.AssemblyAngularVelocity = Vector3.zero -- a collision must not leave the bot spinning
			end
		else
			if lv then stopHover(hum) end
		end
	end)
end

return DoombotController
