--!strict
-- Pure health model (no Roblox deps): hp, optional shield, tiered bleed (auto-clots), limb injuries.
export type BleedCfg = { Drain: number, Clot: number }
export type Cfg = {
	Bleed: { [string]: BleedCfg },
	Injury: { Arm: { SpreadMult: number, ReloadMult: number }, Leg: { SpeedMult: number, SlideCooldownMult: number } },
}
export type State = {
	hp: number, maxHp: number, shield: number, shieldMax: number,
	bleed: string?, bleedT: number, arm: boolean, leg: boolean, dead: boolean,
}

local RANK: { [string]: number } = { Light = 1, Moderate = 2, Severe = 3 }
local Vitals = {}

function Vitals.new(maxHp: number): State
	return { hp = maxHp, maxHp = maxHp, shield = 0, shieldMax = 0, bleed = nil, bleedT = 0, arm = false, leg = false, dead = false }
end

-- Returns (hpLost, shieldAbsorbed, shieldBrokeNow, diedNow). Shield soaks first; overflow does not spill to hp.
function Vitals.damage(s: State, amount: number): (number, number, boolean, boolean)
	if s.dead or amount ~= amount or amount <= 0 then return 0, 0, false, false end
	if s.shield > 0 then
		local soak = math.min(s.shield, amount)
		s.shield -= soak
		return 0, soak, s.shield <= 0, false
	end
	s.hp = math.max(0, s.hp - amount)
	s.dead = s.hp == 0
	return amount, 0, false, s.dead
end

function Vitals.setShield(s: State, capacity: number) s.shield, s.shieldMax = capacity, capacity end

-- A stronger tier replaces a weaker one; the same tier only refreshes its timer.
function Vitals.startBleed(s: State, cfg: Cfg, tier: string)
	if s.dead or not cfg.Bleed[tier] then return end
	if s.bleed == nil or RANK[tier] >= RANK[s.bleed] then
		s.bleed, s.bleedT = tier, cfg.Bleed[tier].Clot
	end
end

-- Returns true exactly once, when bleeding kills.
function Vitals.tick(s: State, cfg: Cfg, dt: number): boolean
	if s.dead or not s.bleed then return false end
	local b = cfg.Bleed[s.bleed]
	s.hp = math.max(0, s.hp - b.Drain * dt)
	s.bleedT -= dt
	if s.bleedT <= 0 then s.bleed = nil end
	if s.hp <= 0 then s.dead = true; s.bleed = nil; return true end
	return false
end

-- level: "Light" (bandage, stops Light+Moderate) or "All" (tourniquet/medkit).
function Vitals.treat(s: State, level: string)
	if not s.bleed then return end
	if level == "All" or RANK[s.bleed] <= 2 then s.bleed = nil end
end

function Vitals.injure(s: State, kind: string)
	if kind == "Arm" then s.arm = true elseif kind == "Leg" then s.leg = true end
end

function Vitals.speedMult(s: State, cfg: Cfg): number return s.leg and cfg.Injury.Leg.SpeedMult or 1 end
function Vitals.slideCooldownMult(s: State, cfg: Cfg): number return s.leg and cfg.Injury.Leg.SlideCooldownMult or 1 end
function Vitals.spreadMult(s: State, cfg: Cfg): number return s.arm and cfg.Injury.Arm.SpreadMult or 1 end
function Vitals.reloadMult(s: State, cfg: Cfg): number return s.arm and cfg.Injury.Arm.ReloadMult or 1 end

return Vitals
