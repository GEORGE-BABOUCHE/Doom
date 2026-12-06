--!strict
-- Pure hero rules (no Roblox deps, spec: tests/Hero/HeroRules.spec.luau): hero cap, slot caps, non-stacking reductions,
-- crowd-control immunity, Doom scaling. Numbers come from the Complete GDD sections 7 and 14.
local HeroRules = {}

-- GDD 14: total heroes allowed by total players (about one per three survivors). Under 4 players (solo tests) = 1 (placeholder).
function HeroRules.cap(players: number): number
	if players >= 15 then return 5 elseif players >= 12 then return 4 elseif players >= 9 then return 3 elseif players >= 6 then return 2 end
	return 1
end

-- picks = { [playerKey] = heroId }. Can `who` pick `hero`? Checks the per-hero slot cap and the total hero cap (their old pick is replaced).
function HeroRules.canPick(picks: { [any]: string }, who: any, hero: string, slots: { [string]: number }, totalCap: number): boolean
	if not slots[hero] then return false end
	local total, same = 0, 0
	for k, h in picks do
		if k ~= who then
			total += 1
			if h == hero then same += 1 end
		end
	end
	return total < totalCap and same < slots[hero]
end

-- Auras/armor do not stack (two Captains are allowed): take the strongest, not the sum. Inputs are damage MULTIPLIERS (0.8 = 20% less).
function HeroRules.strongest(mults: { number }): number
	local m = 1
	for _, v in mults do if v < m then m = v end end
	return m
end

-- Shared stun guardrail: a target cannot be crowd-controlled again until `immunity` seconds after the previous one ends.
-- state = { ccUntil: number, immuneUntil: number }. Returns whether the CC lands.
function HeroRules.tryStagger(state: { ccUntil: number, immuneUntil: number }, now: number, secs: number, immunity: number): boolean
	if now < state.immuneUntil or now < state.ccUntil then return false end
	state.ccUntil = now + secs
	state.immuneUntil = now + secs + immunity
	return true
end

-- GDD 12 launch: speed per axis (flat and up) that throws a body `studs` away on a 45 deg arc (range = 2v^2/g).
function HeroRules.launchSpeed(studs: number, gravity: number): number
	return math.sqrt(math.max(studs, 0) * gravity / 2)
end

-- GDD 14 Doom scaling by active hero count: HP/shield/fuel regen multipliers, Overload gain bonus, extra stun-immunity seconds.
function HeroRules.doomScale(heroes: number): { hp: number, shield: number, fuelRegen: number, overloadGain: number, stunImmunity: number }
	if heroes >= 5 then return { hp = 1.45, shield = 1.30, fuelRegen = 1.20, overloadGain = 1.15, stunImmunity = 4 }
	elseif heroes == 4 then return { hp = 1.30, shield = 1.20, fuelRegen = 1.15, overloadGain = 1.10, stunImmunity = 2 }
	elseif heroes == 3 then return { hp = 1.15, shield = 1.10, fuelRegen = 1.10, overloadGain = 1.05, stunImmunity = 0 } end
	return { hp = 1, shield = 1, fuelRegen = 1, overloadGain = 1, stunImmunity = 0 }
end

return HeroRules
