--!strict
-- Soldier input -> intents (hold to fire, reload, grenade) plus the local feel of Tactical Slide and the chain pull.
-- The server owns ammo, cooldowns and damage. The slide itself is client movement: hold the key, steer with the move
-- keys, release to stop; the server only validates the cooldown.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Aim = require(script.Parent.Aim)
local Rig = require(ReplicatedStorage.Modules.Shared.Rig)
local Inputs = require(script.Parent.Inputs)
local Mover = require(script.Parent.Mover)
local CharacterAnim = require(script.Parent.CharacterAnim)
local Sfx = require(script.Parent.Sfx)
local Vfx = require(script.Parent.Vfx)

local S = Config.Soldier
local player = Players.LocalPlayer
local CombatController = {}

local function me(): (Model?, BasePart?)
	local ch = player.Character
	return ch, ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function tracer(from: Vector3, to: Vector3)
	local len = (to - from).Magnitude
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Material, p.Color, p.Size = Enum.Material.Neon, Color3.fromRGB(255, 220, 90), Vector3.new(0.15, 0.15, len)
	p.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -len / 2)
	p.Parent = workspace
	Debris:AddItem(p, 0.06)
	if len > 0.1 then Vfx.muzzle(from, (to - from) / len) end
end

-- A horizontal LinearVelocity we drive every frame (gravity still applies).
local function newDriver(root: BasePart): LinearVelocity
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(1e5, 0, 1e5)
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VectorVelocity = Vector3.zero
	lv.Parent = root
	return lv
end

type Slide = { t0: number, dir: Vector3, lv: LinearVelocity }
local slide: Slide? = nil
local slideReadyAt = 0
local chainDriver: LinearVelocity? = nil

local function stopSlide(tellServer: boolean)
	local s = slide
	if not s then return end
	slide = nil
	local att = s.lv.Attachment0
	s.lv:Destroy()
	if att then att:Destroy() end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then hum.CameraOffset = Vector3.zero end
	if ch then ch:SetAttribute("SlidingLocal", nil) end
	if tellServer then NetWorkEvents.Combat.SlideStop:FireServer() end
end

local function startSlide(ch: Model, root: BasePart)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local t = os.clock()
	if slide or not hum or t < slideReadyAt or hum.MoveDirection.Magnitude < 0.1 or ch:GetAttribute("ChainHp") then return end -- GDD: while running
	local leg = if ch:GetAttribute("Leg") then Config.Injury.Leg.SlideCooldownMult else 1
	slideReadyAt = t + S.Slide.Cooldown * leg
	NetWorkEvents.Combat.Slide:FireServer()
	slide = { t0 = t, dir = hum.MoveDirection.Unit, lv = newDriver(root) }
	hum.CameraOffset = Vector3.new(0, -S.Slide.HipDrop, 0) -- lower the view while sliding
	ch:SetAttribute("SlidingLocal", true) -- local only: Feel widens the FOV
end

-- Each frame: ease the speed down toward walk speed, let the heading turn toward the move keys, stop when released.
local function stepSlide(dt: number, ch: Model, held: boolean)
	local s = slide
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not s or not hum then return end
	local t = os.clock() - s.t0
	if not held or t >= S.Slide.Duration or ch:GetAttribute("ChainHp") or (ch:GetAttribute("Hp") or 1) <= 0 then stopSlide(true) return end
	local want = hum.MoveDirection
	if want.Magnitude > 0.1 then
		local ang = math.acos(math.clamp(s.dir:Dot(want.Unit), -1, 1))
		local maxTurn = math.rad(S.Slide.TurnDegPerSec) * dt
		s.dir = if ang <= maxTurn then want.Unit else s.dir:Lerp(want.Unit, maxTurn / ang).Unit
	end
	local x = t / S.Slide.Duration
	local ease = 1 - (1 - x) * (1 - x) -- fast at the start, settles into a run
	s.lv.VectorVelocity = s.dir * (S.Slide.Speed + (hum.WalkSpeed - S.Slide.Speed) * ease)
end

-- Arcane Chains stun: while Rooted the server sets our WalkSpeed/JumpHeight to 0; this client also holds itself still and drops to
-- the ground (raycast down, because we may be airborne from a jump or a knockback) instead of hanging in the air.
local function stepRooted(ch: Model, root: BasePart)
	if ch:GetAttribute("Rooted") then
		stopSlide(true)
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if not chainDriver then
			chainDriver = newDriver(root)
			if chainDriver then chainDriver.MaxAxesForce = Vector3.new(1e5, 1e5, 1e5) end
		end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { ch }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -300, 0), params)
		local stand = if hum then Rig.standHeight(hum, root) else 3
		local gap = if hit then root.Position.Y - hit.Position.Y - stand else 0
		if chainDriver then chainDriver.VectorVelocity = Vector3.new(0, if gap > 0.5 then -70 else 0, 0) end
	elseif chainDriver then
		local att = chainDriver.Attachment0
		chainDriver:Destroy()
		if att then att:Destroy() end
		chainDriver = nil
	end
end

function CombatController.Start()
	local actions = Inputs.Start()
	local acc = 0

	actions.SoldierReload.Pressed:Connect(function() NetWorkEvents.Combat.Reload:FireServer() end)
	actions.SoldierSprint.Pressed:Connect(function() NetWorkEvents.Combat.Sprint:FireServer(true) end)
	actions.SoldierSprint.Released:Connect(function() NetWorkEvents.Combat.Sprint:FireServer(false) end)
	for _, kind in { "Revive", "Medkit", "Bandage" } do -- hold to channel, release to cancel
		local a = actions["Soldier" .. kind]
		a.Pressed:Connect(function() NetWorkEvents.Medical.Use:FireServer(kind, true) end)
		a.Released:Connect(function() NetWorkEvents.Medical.Use:FireServer(kind, false) end)
	end
	actions.SoldierSlide.Pressed:Connect(function() local ch, root = me(); if ch and root then startSlide(ch, root) end end)
	actions.SoldierSlide.Released:Connect(function() stopSlide(true) end)
	actions.SoldierThrow.Pressed:Connect(function()
		local ch, root = me()
		local d = ch and root and Aim.dir(ch, root)
		if root and d then NetWorkEvents.Combat.Throw:FireServer(root.Position, d) end
	end)

	-- GDD 12 launch: the server owns the ragdolled body. Drop our own move/slide when it starts; stand up when we get the body back.
	local wasRagdolled = false
	RunService.Heartbeat:Connect(function(dt: number)
		local ch, root = me()
		if not (ch and root) then return end
		local rag = ch:GetAttribute("RagdollUntil") ~= nil
		if rag ~= wasRagdolled then
			wasRagdolled = rag
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if rag then Mover.stop(); stopSlide(true)
			elseif hum and hum.Health > 0 then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
		end
		stepRooted(ch, root)
		stepSlide(dt, ch, actions.SoldierSlide:GetState())
		if (ch:GetAttribute("Hp") or 1) <= 0 then return end
		acc += dt
		if actions.SoldierFire:GetState() then
			if acc >= 1 / S.Rifle.Rate then -- hold to fire
				acc = 0
				local d = Aim.dir(ch, root)
				if d then
					NetWorkEvents.Combat.Fire:FireServer("Rifle", root.Position, d)
					tracer(CharacterAnim.muzzle(ch) or root.Position + Vector3.new(0, 1.5, 0), root.Position + d * 120) -- from the rifle (visual only)
					Sfx.play("Shot", root)
				end
			end
		else
			acc = math.min(acc, 1 / S.Rifle.Rate) -- the first click fires at once
		end
	end)
end

return CombatController
