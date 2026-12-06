--!strict
-- Hero framework (GDD 7/14). A hero is a normal Survivor (downed, revive, medical, win count, Doom targeting all work) with the
-- Hero character attribute + a kit. Heroes keep the Soldier loadout (rifle/slide/medical); hero keys are 1-4 + V.
-- Picks live in the player attribute HeroPick (replicated, validated here). Each hero is a module in this folder exporting
-- { use = function(ctx, slot, aim, hold), tick = function(ctx, dt), mods... }; shared helpers are in ctx.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local HeroRules = require(ReplicatedStorage.Modules.Shared.HeroRules)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local AntiCheat = require(script.Parent.AntiCheatService)
local CombatService = require(script.Parent.CombatService)
local DoomService = require(script.Parent.DoomService)
local Costumes = require(game:GetService("ServerScriptService").Modules.Costumes)

local HeroService = {}
local H = Config.Hero
local SLOTS: { [string]: number } = {}
for id, def in Config.Heroes do SLOTS[id] = def.Slots end

export type Ctx = {
	player: Player?, ch: Model, root: BasePart, hero: string, st: any,
	startCd: (string, number) -> (), onCd: (string) -> boolean, now: () -> number, burst: (Vector3, number) -> (), dash: (number, number) -> (), fly: (number, number) -> (), ballistic: (Vector3, number, number) -> (), stopMove: () -> (),
	enemy: (Model) -> boolean, hitMark: () -> (), trail: (Vector3, Vector3, Color3) -> (), excluding: () -> RaycastParams,
}
type Kit = { use: (Ctx, string, Vector3, boolean) -> (), tick: (Ctx, number) -> (), m1: ((Ctx, Vector3) -> ())?, modifier: ((Model, any, number, Model?) -> number)?, onEquip: ((Ctx) -> ())? }
local kits: { [string]: Kit } = {}
local states: { [Model]: { hero: string, cd: { [string]: number }, [string]: any } } = {}

local function now(): number return os.clock() end
local function serverNow(): number return workspace:GetServerTimeNow() end

local function setMove(ch: Model, kind: string, secs: number, vel: Vector3, speed: number, carry: number)
	ch:SetAttribute("MoveKind", kind); ch:SetAttribute("MoveSecs", secs); ch:SetAttribute("MoveVel", vel)
	ch:SetAttribute("MoveSpeed", speed); ch:SetAttribute("MoveCarry", carry)
	ch:SetAttribute("MoveSeq", ((ch:GetAttribute("MoveSeq") :: number?) or 0) + 1) -- last: clients react to this one
end

local function ctxOf(ch: Model, root: BasePart, st: any): Ctx
	local player = Players:GetPlayerFromCharacter(ch)
	return {
		player = player, ch = ch, root = root, hero = st.hero, st = st,
		now = now,
		-- Scripted movement: the OWNING client takes the character over (Client/Mover) so nothing fights it. MoveKind = vel | dash | fly | ballistic | stop.
		burst = function(vel, secs) setMove(ch, "vel", secs, vel, 0, 0.3) end, -- fixed velocity (lunge, zip)
		dash = function(speed, secs) setMove(ch, "dash", secs, Vector3.zero, speed, 0.35) end, -- instant top speed along the move/look direction
		fly = function(speed, secs) setMove(ch, "fly", secs, Vector3.zero, speed, 0.5) end, -- steerable thrust toward the camera
		ballistic = function(vel, hold, secs) ch:SetAttribute("MoveHold", hold); setMove(ch, "ballistic", secs, vel, hold, 1) end, -- our own gravity, ends on landing
		stopMove = function() setMove(ch, "stop", 0, Vector3.zero, 0, 0) end,
		startCd = function(slot, secs) st.cd[slot] = now() + secs; ch:SetAttribute("Cd" .. slot, serverNow() + secs) end,
		onCd = function(slot) return now() < (st.cd[slot] or 0) end,
		enemy = function(m) local t = CombatService.getTeam(m); return (t == "Doom" or t == "Bot") and CombatService.isAlive(m) end,
		hitMark = function() if player then player:SetAttribute("HitSeq", ((player:GetAttribute("HitSeq") :: number?) or 0) + 1) end end,
		trail = function(a, b, color)
			local len = (b - a).Magnitude
			if len < 0.1 then return end
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material, p.Color, p.Size, p.Transparency = Enum.Material.Neon, color, Vector3.new(0.4, 0.4, len), 0.2
			p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
			p.Parent = workspace
			game:GetService("Debris"):AddItem(p, 0.25)
		end,
		excluding = function() local rp = RaycastParams.new(); rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { ch }; return rp end,
	}
end

local function heroOf(player: Player): (Model?, BasePart?, any?)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local st = ch and states[ch]
	if not (ch and root and st) or workspace:GetAttribute("Phase") ~= "Combat" then return nil end
	if not CombatService.isAlive(ch) or CombatService.isDowned(ch) or ch:GetAttribute("ChainHp") then return nil end
	return ch, root, st
end

-- ---- picking / equipping ---------------------------------------------------------------------------------------

local function picks(): { [Player]: string }
	local out = {}
	for _, p in Players:GetPlayers() do
		local h = p:GetAttribute("HeroPick")
		if typeof(h) == "string" and p:GetAttribute("Role") ~= "Doom" then out[p] = h end
	end
	return out
end

function HeroService.heroCount(): number
	local n = 0
	for _ in picks() do n += 1 end
	return n
end

-- (Re)registers the player's current character as their picked hero (Prep spawns everyone first, then picks land live).
function HeroService.equip(player: Player)
	local ch = player.Character
	local hero = player:GetAttribute("HeroPick")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (ch and root) or typeof(hero) ~= "string" or not kits[hero] or CombatService.getTeam(ch) ~= "Survivor" then return end
	CombatService.register(ch, (Config.Heroes :: any)[hero].Hp or H.Hp, "Survivor", Config.Soldier.WalkSpeed)
	local st = { hero = hero, cd = {}, held = {}, aim = Vector3.zAxis }
	states[ch] = st
	ch.Destroying:Once(function() states[ch] = nil end)
	ch:SetAttribute("Hero", hero)
	Costumes.apply(ch, hero)
	for _, a in { "Medkits", "Bandages" } do ch:SetAttribute(a, nil) end -- heroes carry no Soldier supplies (no medkit, bandage, rifle, grenade)
	ch:SetAttribute("UltCharge", 0)
	for _, slot in { "1", "2", "3", "4", "U" } do ch:SetAttribute("Cd" .. slot, 0) end
	local k = kits[hero]
	if k.onEquip then k.onEquip(ctxOf(ch, root, st)) end
end

-- force = admin: skips the phase and cap checks.
-- Ownership check (EconomyService installs the saved-data one: heroes are bought with Cash). Default: every hero is open.
local owns: (Player, string) -> boolean = function() return true end
function HeroService.setOwnership(fn: (Player, string) -> boolean) owns = fn end

function HeroService.pick(player: Player, hero: string?, force: boolean?): boolean
	if hero == nil then
		player:SetAttribute("HeroPick", nil)
		if player.Character then Costumes.clear(player.Character) end -- back to the player's own look
		return true
	end
	if not kits[hero] then return false end
	if not force then
		if workspace:GetAttribute("Phase") ~= "Prep" or player:GetAttribute("Role") ~= "Soldier" then return false end
		if not owns(player, hero) then return false end -- locked: buy it in the lobby shop
		if not HeroRules.canPick(picks() :: any, player, hero, SLOTS, HeroRules.cap(#Players:GetPlayers())) then return false end
	end
	player:SetAttribute("HeroPick", hero)
	if player.Character then HeroService.equip(player) end
	return true
end

-- ---- aura queries used by other services -------------------------------------------------------------------------

-- Strongest passive Captain aura multiplier for `model` (non-stacking): kind = "ReloadMult" | "ReviveMult" | "BleedMult".
function HeroService.auraMult(model: Model, kind: string): number
	local pos = model:GetPivot().Position
	local best = 1
	for m, st in states do
		if st.hero == "Captain" and m ~= model and CombatService.isAlive(m) then
			local a = Config.Heroes.Captain.Aura
			if (m:GetPivot().Position - pos).Magnitude <= a.Range then best = math.min(best, (a :: any)[kind]) end
		end
	end
	return best
end

-- ---- lifecycle ---------------------------------------------------------------------------------------------------

function HeroService.Start()
	for id in Config.Heroes do
		local mod = script:FindFirstChild(id)
		if mod and mod:IsA("ModuleScript") then kits[id] = require(mod) :: any end
	end
	CombatService.addModifier(function(model, amount, src)
		local st = states[model]
		local k = st and kits[st.hero]
		local rally = if (model:GetAttribute("RallyUntil") or 0) > serverNow() then Config.Heroes.Captain.Rally.DamageMult else 1 -- Captain's Rally armor works on any hero
		return math.min(rally, if st and k and k.modifier then k.modifier(model, st, amount, src) else 1)
	end)
	CombatService.setBleedMult(function(model: Model): number
		local m = HeroService.auraMult(model, "BleedMult")
		return m
	end)
	-- Spider-Man's passive: told when Doom starts an attack within Sense.Range, so the client can flash the direction.
	DoomService.onAttack(function(doom: Model, kind: string)
		for ch, st in states do
			if st.hero ~= "Spider" or not CombatService.isAlive(ch) then continue end
			local to = doom:GetPivot().Position - ch:GetPivot().Position
			if to.Magnitude <= Config.Heroes.Spider.Sense.Range and to.Magnitude > 0.1 then
				ch:SetAttribute("SenseDir", to.Unit)
				ch:SetAttribute("SenseKind", kind)
				ch:SetAttribute("SenseSeq", ((ch:GetAttribute("SenseSeq") :: number?) or 0) + 1)
			end
		end
	end)
	NetWorkEvents.Hero.Pick.OnServerEvent:Connect(function(player: Player, hero: string) HeroService.pick(player, if hero == "" then nil else hero) end)
	NetWorkEvents.Hero.Use.OnServerEvent:Connect(function(player: Player, slot: string, aim: Vector3, hold: boolean)
		if not AntiCheat.validDirection(aim) then return end
		local ch, root, st = heroOf(player)
		if not (ch and root and st) then return end
		if CombatService.isRagdolled(ch) then -- GDD 12: Web Swing and Repulsor Dash recover from a launch; nothing else works meanwhile
			local recover = hold and ((st.hero == "Spider" and slot == "1") or (st.hero == "Iron" and slot == "3" and st.busterEnd == nil))
				and ((ch:GetAttribute("Cd" .. slot) :: number?) or 0) <= workspace:GetServerTimeNow()
			if not recover then return end
			CombatService.getUp(ch)
		end
		st.aim, st.held[slot] = aim, hold
		local k = kits[st.hero]
		if slot == "M" then -- M1: the kit's basic attack; held = auto-repeat from Tick
			if hold and k.m1 then k.m1(ctxOf(ch, root, st), aim) end
			return
		end
		k.use(ctxOf(ch, root, st), slot, aim, hold)
	end)
	NetWorkEvents.Hero.Aim.OnServerEvent:Connect(function(player: Player, aim: Vector3)
		local st = player.Character and states[player.Character]
		if st and AntiCheat.validDirection(aim) then st.aim = aim end
	end)
end

function HeroService.Tick(_, dt: number)
	for ch, st in states do
		local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or not CombatService.isAlive(ch) then continue end
		if CombatService.isDowned(ch) then table.clear(st.held) end -- a release sent while downed is rejected, so drop stale holds here
		local charge = (ch:GetAttribute("UltCharge") :: number?) or 0
		if charge < 100 then ch:SetAttribute("UltCharge", math.min(100, charge + 100 / H.UltChargeSeconds * dt)) end
		local k = kits[st.hero]
		local c = ctxOf(ch, root, st)
		if st.held.M and k.m1 and workspace:GetAttribute("Phase") == "Combat" and not CombatService.isDowned(ch) and not ch:GetAttribute("ChainHp") and not CombatService.isRagdolled(ch) then k.m1(c, st.aim) end
		k.tick(c, dt)
	end
end

return HeroService
