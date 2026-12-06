--!strict
-- Pure payout maths (GDD 15; numbers in Config.Economy). Spec: tests/Economy/Payouts.spec.luau
local Payouts = {}

export type Economy = { DamagePerCash: number, Revive: number, SurvivorWin: number, DoomKillSoldier: number, DoomKillHero: number, DoomWipe: number }

-- Damage to Doom pays 1 per `per` damage. Returns the whole cash to pay now and the damage carried over to the next hit.
function Payouts.fromDamage(carried: number, dealt: number, per: number): (number, number)
	local total = carried + math.max(0, dealt)
	local cash = math.floor(total / per)
	return cash, total - cash * per
end

function Payouts.doomKill(e: Economy, victimIsHero: boolean): number
	return if victimIsHero then e.DoomKillHero else e.DoomKillSoldier
end

-- Round-end bonus for one participant: Survivors' win pays every non-Doom player (converted Doombots included, GDD);
-- Doom's win (full wipe) pays Doom. A draw pays nothing.
function Payouts.roundEnd(e: Economy, winner: string, isDoom: boolean): number
	if winner == "Survivors" and not isDoom then return e.SurvivorWin end
	if winner == "Doom" and isDoom then return e.DoomWipe end
	return 0
end
-- Daily quest step (GDD 21): progress capped at the goal; pays reward * mult once, on the step that reaches the goal.
function Payouts.quest(old: number, add: number, goal: number, reward: number, mult: number): (number, number)
	local new = math.min(goal, old + math.max(0, add))
	return new, if old < goal and new >= goal then math.floor(reward * mult + 0.5) else 0
end

-- 1.5x quest rewards once every quest was done on the 2 days before today (3rd day in a row or later); a missed day resets it.
function Payouts.streakMult(streak: number, streakDay: number, today: number): number
	return if streakDay == today - 1 and streak >= 2 then 1.5 else 1
end

-- Streak after finishing every quest `today`.
function Payouts.nextStreak(streak: number, streakDay: number, today: number): number
	return if streakDay == today then streak elseif streakDay == today - 1 then streak + 1 else 1
end

return Payouts
