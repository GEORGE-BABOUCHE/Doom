--!strict
-- Doom (GDD 8). Server-authoritative: fuel, movement mode, shield, Overload, cooldowns, damage.
-- Clients send intent (ability id + aim, or a movement mode); they own character physics, the server owns the rules.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local AntiCheat = require(script.Parent.AntiCheatService)
local CombatService = require(script.Parent.CombatService)
local HeroRules = require(ReplicatedStorage.Modules.Shared.HeroRules)
local VoxelService = require(script.Parent.VoxelService)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)

local D = Config.Doom
local DoomService = {}

type Chain = { target: Model, endT: number }
type St = {
	combo: number, lastPunch: number, cd: { [string]: number },
	laserEnd: number, laserNext: number, laserDir: Vector3, aim: Vector3,
	fuel: number, mode: string, lastFuelUse: number,
	overload: number, overloadEnd: number, xrayEnd: number,
	shieldOn: boolean, shieldLeft: number, shieldReady: number,
	chains: { Chain },
	scale: typeof(HeroRules.doomScale(0)), -- GDD 14: scaling by active hero count
}
local states: { [Model]: St } = {}
local attackHandlers: { (Model, string) -> () } = {}
-- Spider-Sense etc.: told when Doom STARTS an attack ("Punch" | "Blast" | "Laser" | "Chains").
function DoomService.onAttack(fn: (Model, string) -> ()) table.insert(attackHandlers, fn) end
local function signal(m: Model, kind: string)
	m:SetAttribute("Act", kind); m:SetAttribute("ActSeq", ((m:GetAttribute("ActSeq") :: number?) or 0) + 1) -- clients pose it (CharacterAnim)
	for _, fn in attackHandlers do task.spawn(fn, m, kind) end
end

local function st(m: Model): St
	local s = states[m]
	if not s then
		s = {
			combo = 0, lastPunch = -1e9, cd = {}, laserEnd = 0, laserNext = 0, laserDir = Vector3.zAxis, aim = Vector3.zAxis,
			fuel = D.Fuel.Max, mode = "Walk", lastFuelUse = 0, overload = 0, overloadEnd = 0, xrayEnd = 0,
			shieldOn = false, shieldLeft = D.Shield.Capacity, shieldReady = 0, chains = {}, scale = HeroRules.doomScale(0),
		}
		states[m] = s
		m.Destroying:Once(function() states[m] = nil end)
	end
	return s
end

local function doomOf(player: Player): (Model?, BasePart?, St?)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (ch and root) or player:GetAttribute("Role") ~= "Doom" or workspace:GetAttribute("Phase") ~= "Combat" then return nil end
	if not CombatService.isAlive(ch) or CombatService.getTeam(ch) ~= "Doom" then return nil end
	return ch, root, st(ch)
end

-- Hit checks: punch = oriented BOX overlap, Blast = SPHERE overlap, Chains = RAY, Laser = SPHERECAST (see EasyCast; debug via workspace.DebugHits).
local function survivor(m: Model): boolean return CombatService.getTeam(m) == "Survivor" and CombatService.isAlive(m) end
local function victimsOf(parts: { BasePart }): { Model } return EasyCast.modelsOf(parts, survivor) end
local function excluding(m: Model): RaycastParams
	local p = RaycastParams.new()
	p.FilterType, p.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { m }
	return p
end
local function now(): number return os.clock() end
local function serverNow(): number return workspace:GetServerTimeNow() end
local function overloadOn(s: St): boolean return s.overloadEnd > now() end
local function dmgMult(s: St): number return if overloadOn(s) then D.Overload.DamageMult else 1 end
local function onCd(s: St, id: string): boolean return now() < (s.cd[id] or 0) end
local function startCd(m: Model, s: St, id: string, secs: number)
	s.cd[id] = now() + secs
	m:SetAttribute("Cd" .. id, serverNow() + secs)
end

-- Overload meter (GDD): +2 soldier hit, +15 elimination, +1 voxel cluster, ...
local function gain(m: Model, s: St, amount: number)
	if overloadOn(s) then return end
	s.overload = math.min(D.Overload.Max, s.overload + amount * s.scale.overloadGain)
	m:SetAttribute("Overload", s.overload)
end

-- Tells the attacking player's client a hit landed (crosshair marker).
local function hitMark(p: Player?) if p then p:SetAttribute("HitSeq", ((p:GetAttribute("HitSeq") :: number?) or 0) + 1) end end

-- Doom's walk speed: Overdrive speed when Overdrive, and slowed while the Laser is on.
local function refreshSpeed(m: Model, s: St)
	local base = if s.mode == "Overdrive" then D.Overdrive.Speed else D.WalkSpeed
	CombatService.setBaseSpeed(m, base * (if s.laserEnd > now() then D.Laser.MoveMult else 1))
end

-- "Doom cannot attack while the Energy Shield is up."
local function canAttack(s: St): boolean return not s.shieldOn end

-- GDD 14: Doom scales with the number of active heroes (HP, shield, fuel regen, Overload gain, stun immunity). Called when Combat starts.
function DoomService.applyScaling(heroes: number)
	local sc = HeroRules.doomScale(heroes)
	for m, s in states do
		s.scale = sc
		s.shieldLeft = D.Shield.Capacity * sc.shield
		CombatService.register(m, D.Hp * sc.hp, "Doom", D.WalkSpeed) -- re-register = full health at the new maximum
		m:SetAttribute("StunImmunityExtra", sc.stunImmunity)
	end
end

-- Heroes interrupt Doom (Shield Bash etc.): cancels a running Laser. Not during Overload (GDD: "interrupts Doom outside Overload").
function DoomService.interrupt(m: Model): boolean
	local s = states[m]
	if not s or overloadOn(s) then return false end
	if s.laserEnd > 0 then s.laserEnd = now() end -- Tick sees it expired and cleans up (attribute, speed)
	return true
end

function DoomService.resetCooldowns()
	for m, s in states do
		table.clear(s.cd); s.shieldReady = 0; s.fuel = D.Fuel.Max; s.overload = D.Overload.Max
		for _, id in { "Laser", "Blast", "Chains", "Shield", "XRay" } do m:SetAttribute("Cd" .. id, 0) end
		m:SetAttribute("Fuel", s.fuel); m:SetAttribute("Overload", s.overload)
	end
end

-- ---- attacks ----------------------------------------------------------------------------------------------

local function punch(player: Player, aim: Vector3)
	local ch, root, s = doomOf(player)
	if not (ch and root and s) or not canAttack(s) then return end
	local t = now()
	if t - s.lastPunch < D.Punch.Swing then return end
	s.combo = if t - s.lastPunch > D.Punch.ComboReset then 1 else s.combo % 3 + 1
	s.lastPunch = t
	signal(ch, "Punch")
	local dmg = D.Punch.Damage[s.combo] * dmgMult(s)
	local scale = ch:GetScale()
	local flat = Vector3.new(aim.X, 0, aim.Z)
	if flat.Magnitude < 1e-3 then flat = root.CFrame.LookVector end
	local len = D.Punch.Range
	local cf = CFrame.lookAt(root.Position, root.Position + flat) * CFrame.new(0, 0, -len / 2) -- box starts at Doom, reaches Range ahead
	local box = Vector3.new(D.Punch.BoxWidth * scale / 2, D.Punch.BoxHeight * scale / 2, len)
	for _, v in victimsOf(EasyCast:overlapBox(cf, box, { overlap = EasyCast.overlapParams(nil, { ch }) })) do
		CombatService.damage(v, dmg, player, if s.combo == 3 then { bleed = "Moderate" } else nil) -- 3rd hit = Moderate bleed
		if s.combo == 3 then CombatService.launch(v, root.Position, if overloadOn(s) then Config.Launch.OverloadPunch else Config.Launch.Punch3) end
		gain(ch, s, D.Overload.GainSoldier)
		hitMark(player)
	end
	ch:SetAttribute("Combo", s.combo)
end

local function blast(player: Player)
	local ch, root, s = doomOf(player)
	if not (ch and root and s) or not canAttack(s) or onCd(s, "Blast") then return end
	startCd(ch, s, "Blast", D.Blast.Cooldown)
	signal(ch, "Blast")
	local pos = root.Position
	local mult = dmgMult(s)
	local outer = D.Blast.OuterRadius * (if overloadOn(s) then D.Overload.BlastRadiusMult else 1)
	local inner = D.Blast.InnerRadius * (if overloadOn(s) then D.Overload.BlastRadiusMult else 1)
	if VoxelService.damageSphere(pos, outer, 400, player) > 0 then gain(ch, s, D.Overload.GainVoxelCluster) end
	for _, v in victimsOf(EasyCast:overlapSphere(pos, outer, { overlap = EasyCast.overlapParams(nil, { ch }) })) do
		local d = (v:GetPivot().Position - pos).Magnitude
		CombatService.damage(v, (if d <= inner then D.Blast.Inner else D.Blast.Outer) * mult, player, { bleed = D.Blast.Bleed })
		CombatService.launch(v, pos, if d <= inner then Config.Launch.Blast else Config.Launch.Explosion) -- GDD 12 "direct" = inner radius
		gain(ch, s, D.Overload.GainSoldier)
		hitMark(player)
	end
	ch:SetAttribute("BlastSeq", ((ch:GetAttribute("BlastSeq") :: number?) or 0) + 1) -- clients shake the camera on change
	local e = Instance.new("Explosion") -- visual only
	e.Position, e.BlastRadius, e.BlastPressure, e.DestroyJointRadiusPercent = pos, outer, 0, 0
	e.Visible = false; e:SetAttribute("Fx", "Boom"); e:SetAttribute("FxColor", Color3.fromRGB(90, 255, 130)) -- cartoon blast on clients (Vfx)
	e.Parent = workspace
end

local function laser(player: Player, aim: Vector3)
	local ch, root, s = doomOf(player)
	if not (ch and root and s) or not canAttack(s) or onCd(s, "Laser") or s.laserEnd > now() then return end
	startCd(ch, s, "Laser", D.Laser.Cooldown)
	signal(ch, "Laser")
	-- The beam starts where Doom faces and swings toward the aim at the capped rate (his body follows it on the client).
	local look = root.CFrame.LookVector
	local start = Vector3.new(look.X, aim.Y, look.Z)
	s.laserEnd, s.laserNext, s.laserDir, s.aim = now() + D.Laser.Duration, now(), if start.Magnitude > 1e-3 then start.Unit else aim, aim
	ch:SetAttribute("LaserUntil", serverNow() + D.Laser.Duration)
	refreshSpeed(ch, s) -- GDD-style: aiming a beam means you cannot sprint
end

-- Arcane Chains (STUN): the survivor nearest the aim line is rooted to the ground (no walking, no jumping, slide/reload/
-- grenade blocked) until the chain breaks or the stun ends. The chain has Hp; rifle shots at the chained player, or by them,
-- chip it (see SoldierService.shoot). The victim's client keeps itself on the ground (it raycasts down).
local function chains(player: Player, aim: Vector3)
	local ch, root, s = doomOf(player)
	if not (ch and root and s) or not canAttack(s) or onCd(s, "Chains") then return end
	-- One thin ray from Doom through the crosshair point (the client sends root -> crosshair, so there is no camera parallax).
	local hit = EasyCast:rayCast(root.Position, aim * D.Chains.Range, { params = excluding(ch) })
	local best = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while best and best.Parent and best.Parent:IsA("Model") do best = best.Parent end
	if not (best and survivor(best)) or best:GetAttribute("ChainHp") then return end
	startCd(ch, s, "Chains", D.Chains.Cooldown)
	signal(ch, "Chains")
	best:SetAttribute("ChainHp", D.Chains.Hp)
	CombatService.setRooted(best, true)
	table.insert(s.chains, { target = best, endT = now() + D.Chains.StunSeconds })
	CombatService.damage(best, 1, player, { bleed = D.Chains.Bleed }) -- Moderate bleed
	hitMark(player)
end

local function releaseChain(c: Chain)
	c.target:SetAttribute("ChainHp", nil)
	CombatService.setRooted(c.target, false)
end

-- ---- defence / utility ------------------------------------------------------------------------------------

local function shield(player: Player)
	local ch, _, s = doomOf(player)
	if not (ch and s) then return end
	if s.shieldOn then -- drop it, keeping what is left
		s.shieldOn = false
		s.shieldLeft = CombatService.getState(ch).shield
		CombatService.setShield(ch, 0)
	elseif now() >= s.shieldReady then
		s.shieldOn = true
		CombatService.setShield(ch, s.shieldLeft)
		CombatService.setShieldMax(ch, D.Shield.Capacity * s.scale.shield)
	end
	ch:SetAttribute("ShieldOn", s.shieldOn)
end

local function xray(player: Player)
	local ch, _, s = doomOf(player)
	if not (ch and s) or onCd(s, "XRay") then return end
	startCd(ch, s, "XRay", D.XRay.Cooldown)
	s.xrayEnd = now() + D.XRay.Duration
	ch:SetAttribute("XRayUntil", serverNow() + D.XRay.Duration)
end

local function overload(player: Player)
	local ch, _, s = doomOf(player)
	if not (ch and s) or overloadOn(s) or s.overload < D.Overload.Max then return end
	s.overload = 0
	s.overloadEnd = now() + D.Overload.Duration
	ch:SetAttribute("Overload", 0)
	ch:SetAttribute("OverloadUntil", serverNow() + D.Overload.Duration)
end

local function grounded(ch: Model, root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ch }
	return workspace:Raycast(root.Position, Vector3.new(0, -(ch:GetExtentsSize().Y / 2 + 2), 0), params) ~= nil
end

-- Movement mode. Overdrive only starts on the ground; both need fuel. The client moves the character; the server
-- meters fuel and cuts the mode when it runs out.
local function setMode(player: Player, mode: string)
	local ch, root, s = doomOf(player)
	if not (ch and root and s) then return end
	if mode ~= "Walk" and (s.fuel <= 0.5 or (mode == "Overdrive" and not grounded(ch, root))) then mode = "Walk" end
	if mode ~= "Walk" and mode ~= "Overdrive" and mode ~= "Flight" then mode = "Walk" end
	s.mode = mode
	ch:SetAttribute("Mode", mode)
	refreshSpeed(ch, s)
end

function DoomService.Start()
	CombatService.onShieldBroken(function(m: Model)
		local s = states[m]
		if not s or not s.shieldOn then return end
		s.shieldOn, s.shieldLeft, s.shieldReady = false, D.Shield.Capacity * s.scale.shield, now() + D.Shield.Cooldown -- full again after the 18 s cooldown
		m:SetAttribute("ShieldOn", false)
		m:SetAttribute("CdShield", serverNow() + D.Shield.Cooldown)
	end)
	CombatService.onDied(function(model: Model, source: any)
		-- +15 Overload for an elimination by Doom
		local src = if typeof(source) == "Instance" and source:IsA("Player") then source.Character else nil
		local s = src and states[src]
		if src and s and model:GetAttribute("Team") == "Survivor" then gain(src, s, D.Overload.GainElimination) end
	end)
	NetWorkEvents.Doom.Punch.OnServerEvent:Connect(function(player: Player, aim: Vector3)
		if AntiCheat.validDirection(aim) then punch(player, aim) end
	end)
	NetWorkEvents.Doom.Aim.OnServerEvent:Connect(function(player: Player, aim: Vector3)
		local ch = player.Character
		local s = ch and states[ch]
		if s and AntiCheat.validDirection(aim) then s.aim = aim end
	end)
	NetWorkEvents.Doom.Move.OnServerEvent:Connect(function(player: Player, mode: string) setMode(player, mode) end)
	NetWorkEvents.Doom.UseAbility.OnServerEvent:Connect(function(player: Player, id: string, aim: Vector3)
		if not AntiCheat.validDirection(aim) then return end
		if id == "Blast" then blast(player) elseif id == "Laser" then laser(player, aim) elseif id == "Chains" then chains(player, aim)
		elseif id == "Shield" then shield(player) elseif id == "XRay" then xray(player) elseif id == "Overload" then overload(player) end
	end)
end

-- Per-frame: fuel, movement destruction, Laser beam, chains, Overload expiry.
function DoomService.Tick(_, dt: number)
	local t = now()
	for m, s in states do
		if not CombatService.isAlive(m) then
			for _, c in s.chains do releaseChain(c) end
			table.clear(s.chains)
			continue
		end
		local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then continue end
		local player = Players:GetPlayerFromCharacter(m)

		-- fuel: drain while Overdrive/Flight, regen on the ground after a short delay
		if s.mode ~= "Walk" then
			local drain = (if s.mode == "Overdrive" then D.Fuel.OverdriveDrain else D.Fuel.FlightDrain) * (if overloadOn(s) then D.Overload.FuelDrainMult else 1)
			s.fuel = math.max(0, s.fuel - drain * dt)
			s.lastFuelUse = t
			if s.fuel <= 0 then s.mode = "Walk"; m:SetAttribute("Mode", "Walk"); refreshSpeed(m, s) end
			-- moving through structures destroys them (Overdrive and Flight both)
			local v = root.AssemblyLinearVelocity
			local ahead = root.Position + Vector3.new(v.X, v.Y * 0.5, v.Z) * 0.12
			-- floors are destructible too: keep the sphere's bottom at Doom's feet so moving never digs a trench under him (R6: feet = root - 3 x scale)
			ahead = Vector3.new(ahead.X, math.max(ahead.Y, root.Position.Y - 3 * m:GetScale() + D.Overdrive.DestroyRadius + 0.25), ahead.Z)
			if VoxelService.damageSphere(ahead, D.Overdrive.DestroyRadius, D.Overdrive.DestroyDamage, m) > 0 then gain(m, s, D.Overload.GainVoxelCluster) end
		elseif t - s.lastFuelUse >= D.Fuel.RegenDelay and grounded(m, root) then
			local moving = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 1
			s.fuel = math.min(D.Fuel.Max, s.fuel + (if moving then D.Fuel.RegenWalk else D.Fuel.RegenStill) * s.scale.fuelRegen * dt)
		end
		if math.abs((m:GetAttribute("Fuel") or -1) - s.fuel) > 0.4 then m:SetAttribute("Fuel", s.fuel) end

		if s.overloadEnd > 0 and t >= s.overloadEnd then s.overloadEnd = 0; m:SetAttribute("OverloadUntil", 0) end
		if s.xrayEnd > 0 and t >= s.xrayEnd then s.xrayEnd = 0 end

		-- chains: release when the chain breaks, the stun ends, or the target dies
		for i = #s.chains, 1, -1 do
			local c = s.chains[i]
			local hp = c.target:GetAttribute("ChainHp")
			if not CombatService.isAlive(c.target) or typeof(hp) ~= "number" or hp <= 0 or t >= c.endT then
				releaseChain(c)
				table.remove(s.chains, i)
			end
		end

		-- laser: the beam turns toward the aim at a capped rate (server-side, so it cannot be flicked)
		if s.laserEnd > t then
			local ang = math.acos(math.clamp(s.laserDir:Dot(s.aim), -1, 1))
			local maxStep = math.rad(D.Laser.TurnDegPerSec) * dt
			s.laserDir = if ang <= maxStep then s.aim else s.laserDir:Lerp(s.aim, maxStep / ang).Unit
			m:SetAttribute("LaserDir", s.laserDir)
			if t >= s.laserNext then
				s.laserNext = t + D.Laser.Tick
				local origin = root.Position + Vector3.new(0, 1.5 * m:GetScale(), 0)
				local hit = EasyCast:sphereCast(origin, D.Laser.Radius * m:GetScale(), s.laserDir * D.Laser.Range, { params = excluding(m) })
				if hit then
					local victim = hit.Instance:FindFirstAncestorOfClass("Model")
					if victim and CombatService.getTeam(victim) == "Survivor" then
						CombatService.damage(victim, D.Laser.Damage * dmgMult(s), player or m, { bleed = D.Laser.Bleed })
						gain(m, s, D.Overload.GainSoldier)
						hitMark(player)
					end
					if VoxelService.damageSphere(hit.Position, D.Laser.CarveRadius, D.Laser.CarveDamage, m) > 0 then gain(m, s, D.Overload.GainVoxelCluster) end
				end
			end
		elseif s.laserEnd > 0 then
			s.laserEnd = 0
			m:SetAttribute("LaserUntil", 0)
			refreshSpeed(m, s)
		end
	end
end

-- Called when a Doom character (re)spawns: fresh fuel, no cooldowns, Overload empty.
function DoomService.onSpawn(ch: Model)
	states[ch] = nil
	local s = st(ch)
	for _, id in { "Laser", "Blast", "Chains", "Shield", "XRay" } do ch:SetAttribute("Cd" .. id, 0) end
	ch:SetAttribute("Fuel", s.fuel); ch:SetAttribute("Overload", 0); ch:SetAttribute("Mode", "Walk"); ch:SetAttribute("ShieldOn", false)
end

-- Dev helper: full fuel/Overload, no cooldowns.
function DoomService.refill() DoomService.resetCooldowns() end

return DoomService
