-- run: luau tests/Economy/Payouts.spec.luau
local P = require("../../src/ReplicatedStorage/Modules/Shared/Payouts")
local E = { DamagePerCash = 20, Revive = 35, SurvivorWin = 120, DoomKillSoldier = 30, DoomKillHero = 70, DoomWipe = 150 }
-- damage to Doom: 1 per 20, remainder carried, never negative
local c, r = P.fromDamage(0, 45, 20); assert(c == 2 and r == 5, "45 dmg = 2 cash, 5 carried")
c, r = P.fromDamage(r, 15, 20); assert(c == 1 and r == 0, "carried 5 + 15 = 1 cash")
c, r = P.fromDamage(7, -10, 20); assert(c == 0 and r == 7, "negative damage pays nothing")
-- kills
assert(P.doomKill(E, false) == 30 and P.doomKill(E, true) == 70)
-- round end
assert(P.roundEnd(E, "Survivors", false) == 120 and P.roundEnd(E, "Survivors", true) == 0)
assert(P.roundEnd(E, "Doom", true) == 150 and P.roundEnd(E, "Doom", false) == 0)
assert(P.roundEnd(E, "Draw", true) == 0 and P.roundEnd(E, "Draw", false) == 0)
-- daily quests: capped progress, paid once on the step that reaches the goal
local v, pay = P.quest(1, 1, 3, 150, 1); assert(v == 2 and pay == 0)
v, pay = P.quest(2, 5, 3, 150, 1); assert(v == 3 and pay == 150, "crossing pays once, capped")
v, pay = P.quest(3, 1, 3, 150, 1); assert(v == 3 and pay == 0, "already done pays nothing")
v, pay = P.quest(4900, 300, 5000, 200, 1.5); assert(v == 5000 and pay == 300, "streak 1.5x")
-- streak: 3rd day in a row (streak 2 ending yesterday) pays 1.5x; a missed day resets
assert(P.streakMult(2, 9, 10) == 1.5 and P.streakMult(1, 9, 10) == 1 and P.streakMult(5, 8, 10) == 1)
assert(P.nextStreak(0, 0, 10) == 1 and P.nextStreak(1, 9, 10) == 2 and P.nextStreak(2, 10, 10) == 2 and P.nextStreak(4, 7, 10) == 1)
print("Payouts OK")
