--!strict
-- Tactical Soldier kit (GDD 5): Assault Rifle (mag, reload, spread), Tactical Slide cooldown, Explosive.
-- Works for players AND AI soldiers (shoot() takes any registered model). Client sends intent only.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Vitals = require(script.Parent.CombatService.Vitals)
local AntiCheat = require(script.Parent.AntiCheatService)
local CombatService = require(script.Parent.CombatService)
local MedicalService = require(script.Parent.MedicalService)
local HeroService = require(script.Parent.HeroService)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)

local S = Config.Soldier
local SoldierService = {}

type St = { ammo: number, reloadEnd: number, lastShot: number, charges: number, recharge: number, slideReady: number, infinite: boolean }
local states: { [Model]: St } = {}
local TARGETS: { [string]: boolean } = { Doom = true, Bot = true } -- survivors never damage each other

local function playerOf(m: Model): Player? return Players:GetPlayerFromCharacter(m) end

local function publish(m: Model, st: St)
	m:SetAttribute("Ammo", st.ammo)
	m:SetAttribute("Charges", st.charges)
	m:SetAttribute("Reloading", st.reloadEnd > 0)
end

-- Full kit for a (re)spawned soldier. infinite = AI soldiers never run dry.
function SoldierService.refill(m: Model, infinite: boolean?)
	local st: St = { ammo = S.Rifle.Mag, reloadEnd = 0, lastShot = 0, charges = S.Explosive.Charges, recharge = 0, slideReady = 0, infinite = infinite == true }
	states[m] = st
	publish(m, st)
	MedicalService.refill(m)
	m.Destroying:Once(function() states[m] = nil end)
end

local function startReload(m: Model, st: St)
	if st.reloadEnd > 0 or st.ammo >= S.Rifle.Mag or m:GetAttribute("ChainHp") then return end -- chains interrupt reloads
	local state = CombatService.getState(m)
	st.reloadEnd = os.clock() + S.Rifle.Reload * (if state then Vitals.reloadMult(state, Config) else 1) * HeroService.auraMult(m, "ReloadMult")
	publish(m, st)
end

-- Heroes whose weapon is not the rifle (Captain America: his shield) cannot shoot or throw grenades.
local function noRifle(m: Model): boolean
	local h = m:GetAttribute("Hero")
	local def = if typeof(h) == "string" then (Config.Heroes :: any)[h] else nil
	return def ~= nil and def.NoRifle == true
end

-- One rifle shot. Returns the hit model (or nil). Used by the fire event and by AI soldiers.
function SoldierService.shoot(m: Model, origin: Vector3, dir: Vector3): Model?
	if noRifle(m) then return nil end
	local st = states[m]
	local state = CombatService.getState(m)
	if not st or not state or state.dead or state.downed then return nil end
	local now = os.clock()
	if st.reloadEnd > 0 or st.ammo <= 0 then return nil end
	if now - st.lastShot < 0.9 / S.Rifle.Rate then return nil end
	st.lastShot = now
	if not st.infinite then st.ammo -= 1 end
	if st.ammo <= 0 then startReload(m, st) end
	publish(m, st)

	local spread = math.rad(S.Rifle.SpreadDeg) * Vitals.spreadMult(state, Config) * (if st.infinite then Config.Bots.AiSpreadMult else 1)
	local d = (CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles((math.random() - 0.5) * 2 * spread, (math.random() - 0.5) * 2 * spread, 0)).LookVector
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { m }
	local hit = EasyCast:rayCast(origin, d * S.Rifle.Range, { params = params })
	m:SetAttribute("ShotTo", if hit then hit.Position else origin + d * S.Rifle.Range) -- every client draws the tracer + recoil (CharacterAnim)
	m:SetAttribute("ShotSeq", ((m:GetAttribute("ShotSeq") :: number?) or 0) + 1)
	local target = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	-- Arcane Chains: shooting while chained struggles against your own chain; a teammate's shot at a chained survivor chips it.
	local own = m:GetAttribute("ChainHp")
	if typeof(own) == "number" and not st.infinite then m:SetAttribute("ChainHp", own - S.Rifle.Damage) end -- AI soldiers do not struggle
	local theirs = target and target ~= m and target:GetAttribute("ChainHp")
	if target and typeof(theirs) == "number" and CombatService.getTeam(target) == "Survivor" then target:SetAttribute("ChainHp", theirs - S.Rifle.Damage) end
	if target and TARGETS[CombatService.getTeam(target) :: string] then
		CombatService.damage(target, S.Rifle.Damage, playerOf(m) or m)
		local shooter = playerOf(m)
		if shooter then shooter:SetAttribute("HitSeq", ((shooter:GetAttribute("HitSeq") :: number?) or 0) + 1) end -- client hit marker
		return target
	end
	return nil
end

local function explode(m: Model, pos: Vector3)
	local e = Instance.new("Explosion") -- visual only: no pressure, no joint breaking
	e.Position, e.BlastRadius, e.BlastPressure, e.DestroyJointRadiusPercent = pos, S.Explosive.Radius, 0, 0
	e.Visible = false; e:SetAttribute("Fx", "Boom"); e:SetAttribute("FxColor", Color3.fromRGB(255, 190, 90)) -- cartoon blast on clients (Vfx)
	e.Parent = workspace
	EasyCast:showSphere(pos, S.Explosive.Radius)
	CombatService.applyRadial(pos, S.Explosive.Radius, S.Explosive.Damage, playerOf(m) or m, TARGETS)
end

function SoldierService.throw(m: Model, origin: Vector3, dir: Vector3): boolean
	if noRifle(m) then return false end
	local st, state = states[m], CombatService.getState(m)
	if not st or not state or state.dead or state.downed or (st.charges <= 0 and not st.infinite) or m:GetAttribute("ChainHp") then return false end
	if not st.infinite then st.charges -= 1 end
	publish(m, st)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = Enum.PartType.Ball, Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(40, 40, 40), Enum.Material.Metal
	p.CFrame = CFrame.new(origin + dir * 2)
	p.CanQuery = false
	p:SetAttribute("Fx", "Grenade") -- clients draw the modelled grenade + fuse sparks on it (Vfx)
	p.Parent = workspace
	p.AssemblyLinearVelocity = dir * S.Explosive.Speed + Vector3.new(0, 12, 0)
	local att = Instance.new("Attachment")
	att.Parent = p
	local lift = Instance.new("VectorForce") -- cancels part of gravity so a throw carries 30+ studs
	lift.Attachment0, lift.RelativeTo = att, Enum.ActuatorRelativeTo.World
	lift.Force = Vector3.new(0, workspace.Gravity * p.AssemblyMass * (1 - S.Explosive.GravityScale), 0)
	lift.Parent = p
	Debris:AddItem(p, S.Explosive.Fuse + 0.5)
	local armed = os.clock() + 0.1 -- ignore the throw leaving the hand
	local function detonate()
		if p.Parent then explode(m, p.Position); p:Destroy() end
	end
	p.Touched:Connect(function(other: BasePart)
		if os.clock() >= armed and not other:IsDescendantOf(m) then detonate() end -- explodes on impact
	end)
	task.delay(S.Explosive.Fuse, detonate) -- or when the fuse runs out
	return true
end

function SoldierService.Start()
	local function mine(player: Player): (Model?, Vector3?)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if CombatService.isRagdolled(ch) then return nil, nil end -- no shooting or throwing while launched
		if not ch or CombatService.getTeam(ch) ~= "Survivor" or not CombatService.isAlive(ch) then return nil, nil end -- lobby characters are not combatants
		return ch, root and root.Position
	end
	NetWorkEvents.Combat.Fire.OnServerEvent:Connect(function(player: Player, weapon: string, origin: Vector3, dir: Vector3)
		local ch, pos = mine(player)
		if weapon ~= "Rifle" or not ch or not pos then return end
		if not AntiCheat.validDirection(dir) or not AntiCheat.withinRange(origin, pos, Config.Combat.MaxOriginDrift) then return end
		SoldierService.shoot(ch, origin, dir)
	end)
	-- Sprint: hold Shift, no stamina. Speed is applied by CombatService (Sprinting attribute); only upright Survivors sprint.
	NetWorkEvents.Combat.Sprint.OnServerEvent:Connect(function(player: Player, hold: boolean)
		local ch = player.Character
		if not ch or CombatService.getTeam(ch) ~= "Survivor" or ch:GetAttribute("Hero") then return end -- heroes have no sprint
		ch:SetAttribute("Sprinting", if hold and not CombatService.isDowned(ch) then true else nil)
		CombatService.refreshSpeed(ch)
	end)
	NetWorkEvents.Combat.Reload.OnServerEvent:Connect(function(player: Player)
		local ch = player.Character
		local st = ch and states[ch]
		if ch and st then startReload(ch, st) end
	end)
	NetWorkEvents.Combat.Slide.OnServerEvent:Connect(function(player: Player)
		local ch = player.Character
		local st, state = ch and states[ch], ch and CombatService.getState(ch)
		if not (ch and st and state) or state.dead or state.downed or ch:GetAttribute("Hero") then return end -- heroes have no slide
		local now = os.clock()
		if now < st.slideReady or ch:GetAttribute("ChainHp") or CombatService.isRagdolled(ch) then return end
		st.slideReady = now + S.Slide.Cooldown * Vitals.slideCooldownMult(state, Config)
		ch:SetAttribute("SlideUntil", workspace:GetServerTimeNow() + S.Slide.Duration) -- hitbox-lowering hook for later
	end)
	NetWorkEvents.Combat.SlideStop.OnServerEvent:Connect(function(player: Player)
		if player.Character then player.Character:SetAttribute("SlideUntil", 0) end -- key released: sliding ended early
	end)
	NetWorkEvents.Combat.Throw.OnServerEvent:Connect(function(player: Player, origin: Vector3, dir: Vector3)
		local ch, pos = mine(player)
		if not ch or not pos then return end
		if not AntiCheat.validDirection(dir) or not AntiCheat.withinRange(origin, pos, Config.Combat.MaxOriginDrift) then return end
		SoldierService.throw(ch, origin, dir)
	end)
end

function SoldierService.Tick(_, dt: number)
	local now = os.clock()
	for m, st in states do
		if st.reloadEnd > 0 and now >= st.reloadEnd then st.ammo, st.reloadEnd = S.Rifle.Mag, 0; publish(m, st) end
		if st.charges < S.Explosive.Charges then
			st.recharge += dt
			if st.recharge >= S.Explosive.Recharge then st.recharge, st.charges = 0, st.charges + 1; publish(m, st) end
		end
	end
end

return SoldierService
