--!strict
-- Server-only health: registry, flat damage (shield first), tiered bleed, limb injuries, Died signal.
-- Weapons live in SoldierService / DoomService; they only call damage() / applyRadial() here.
-- Replicates to clients via model attributes: Team, Hp, MaxHp, Shield, ShieldMax, Bleed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local CollectionService = game:GetService("CollectionService")
local Vitals = require(script.Vitals)

local CombatService = {}
export type Opts = { bleed: string?, injury: string? }

local combatants: { [Model]: Vitals.State } = {}
local baseSpeed: { [Model]: number } = {}
local diedHandlers: { (Model, any) -> () } = {}
local shieldHandlers: { (Model) -> () } = {}

-- Distance from a point to the nearest surface of the model's bounding box (so big targets like Doom are not measured from the centre).
local function distanceTo(model: Model, pos: Vector3): number
	local cf, size = model:GetBoundingBox()
	local local_ = cf:PointToObjectSpace(pos)
	local half = size / 2
	local clamped = Vector3.new(math.clamp(local_.X, -half.X, half.X), math.clamp(local_.Y, -half.Y, half.Y), math.clamp(local_.Z, -half.Z, half.Z))
	return (local_ - clamped).Magnitude
end

function CombatService.onDied(fn: (Model, any) -> ()) table.insert(diedHandlers, fn) end
function CombatService.onShieldBroken(fn: (Model) -> ()) table.insert(shieldHandlers, fn) end

local function sync(model: Model, s: Vitals.State)
	model:SetAttribute("Hp", s.hp)
	model:SetAttribute("Shield", s.shield)
	model:SetAttribute("Bleed", s.bleed)
	model:SetAttribute("Arm", s.arm)
	model:SetAttribute("Leg", s.leg)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = if model:GetAttribute("Rooted") then 0 else (baseSpeed[model] or 16) * Vitals.speedMult(s, Config) end
end

-- team: "Survivor" | "Doom" | "Bot". Registering again resets the model (full heal, injuries, shield).
function CombatService.register(model: Model, maxHp: number, team: string, speed: number?)
	local hum = model:FindFirstChildOfClass("Humanoid")
	baseSpeed[model] = speed or (hum and hum.WalkSpeed) or 16
	local first = combatants[model] == nil
	combatants[model] = Vitals.new(maxHp)
	model:SetAttribute("Team", team)
	if team == "Doom" then CollectionService:AddTag(model, "DoomUnit") else CollectionService:RemoveTag(model, "DoomUnit") end
	if team == "Survivor" then CollectionService:AddTag(model, "SurvivorUnit") else CollectionService:RemoveTag(model, "SurvivorUnit") end
	model:SetAttribute("MaxHp", maxHp)
	model:SetAttribute("ShieldMax", 0)
	sync(model, combatants[model])
	if first then model.Destroying:Once(function() combatants[model] = nil; baseSpeed[model] = nil end) end
end

local function finish(model: Model, s: Vitals.State, source: any, died: boolean)
	sync(model, s)
	if died then
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = 0 end
		for _, fn in diedHandlers do task.spawn(fn, model, source) end
	end
end

-- Flat damage (GDD has no locational multipliers). opts: bleed tier and/or limb injury to apply.
function CombatService.damage(model: Model, amount: number, source: any, opts: Opts?)
	local s = combatants[model]
	if not s or model:GetAttribute("God") then return end
	local lost, _, brokeNow, died = Vitals.damage(s, amount)
	if brokeNow then for _, fn in shieldHandlers do task.spawn(fn, model) end end
	if opts and lost > 0 then
		if opts.bleed then Vitals.startBleed(s, Config, opts.bleed) end
		if opts.injury then Vitals.injure(s, opts.injury) end
	end
	finish(model, s, source, died)
end

-- Sets the current shield (and the displayed max if it is higher).
function CombatService.setShield(model: Model, amount: number)
	local s = combatants[model]
	if not s then return end
	s.shield = amount
	s.shieldMax = math.max(s.shieldMax, amount)
	model:SetAttribute("ShieldMax", s.shieldMax)
	sync(model, s)
end
function CombatService.setShieldMax(model: Model, max: number)
	local s = combatants[model]
	if not s then return end
	s.shieldMax = max
	model:SetAttribute("ShieldMax", max)
end

-- Flat damage to everything of the given teams inside radius (GDD explosive: 90 flat, 10 studs). Also hits voxels.
function CombatService.applyRadial(pos: Vector3, radius: number, dmg: number, source: any, teams: { [string]: boolean }, opts: Opts?)
	local vox = script.Parent:FindFirstChild("VoxelService")
	if vox then require(vox :: ModuleScript).damageSphere(pos, radius, dmg, source) end
	for model in combatants do
		if teams[model:GetAttribute("Team") :: string] and distanceTo(model, pos) <= radius then
			CombatService.damage(model, dmg, source, opts)
		end
	end
end

function CombatService.Tick(_, dt: number)
	for model, s in combatants do
		if not s.dead then
			local before = s.hp
			local died = Vitals.tick(s, Config, dt)
			if died then finish(model, s, "Bleed", true) elseif s.hp ~= before then sync(model, s) end
		end
	end
end

-- Queries
function CombatService.inRadius(team: string, pos: Vector3, radius: number): { Model }
	local out = {}
	for model, s in combatants do
		if not s.dead and model:GetAttribute("Team") == team and distanceTo(model, pos) <= radius then table.insert(out, model) end
	end
	return out
end
function CombatService.getState(model: Model): Vitals.State? return combatants[model] end
function CombatService.getHp(model: Model): number? local s = combatants[model]; return s and s.hp end
function CombatService.isAlive(model: Model?): boolean
	local s = model and combatants[model]
	return s ~= nil and not s.dead
end
function CombatService.getTeam(model: Model): string? return if combatants[model] then model:GetAttribute("Team") :: string else nil end
function CombatService.count(team: string, aliveOnly: boolean): number
	local n = 0
	for model, s in combatants do
		if model:GetAttribute("Team") == team and (not aliveOnly or not s.dead) then n += 1 end
	end
	return n
end

-- Admin/dev helpers
function CombatService.setHp(model: Model, hp: number)
	local s = combatants[model]
	if not s then return end
	local was = s.dead
	s.hp = math.clamp(hp, 0, s.maxHp)
	s.dead = s.hp == 0
	finish(model, s, "Admin", s.dead and not was)
end
function CombatService.treat(model: Model, level: string)
	local s = combatants[model]
	if s then Vitals.treat(s, level); sync(model, s) end
end
function CombatService.reset(model: Model)
	local s = combatants[model]
	if s then CombatService.register(model, s.maxHp, model:GetAttribute("Team") :: string, baseSpeed[model]) end
end
-- Rooted = cannot walk or jump (Arcane Chains). Restores the original jump height when released.
function CombatService.setRooted(model: Model, on: boolean)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local s = combatants[model]
	if not (hum and s) then return end
	if on and not model:GetAttribute("Rooted") then
		model:SetAttribute("JumpHeightBefore", hum.JumpHeight)
		hum.JumpHeight = 0
	elseif not on and model:GetAttribute("Rooted") then
		hum.JumpHeight = (model:GetAttribute("JumpHeightBefore") :: number?) or 7.2
	end
	model:SetAttribute("Rooted", if on then true else nil)
	sync(model, s)
end

function CombatService.setBaseSpeed(model: Model, speed: number)
	baseSpeed[model] = speed
	local s = combatants[model]
	if s then sync(model, s) end
end

return CombatService
