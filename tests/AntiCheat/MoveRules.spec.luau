-- run: luau tests/AntiCheat/MoveRules.spec.luau
local R = require("../../src/ServerScriptService/Services/AntiCheatService/MoveRules")
local G = { Slack = 1.3, Extra = 3, MaxPing = 0.5 } -- Config.MoveGuard
local W, PING = 0.5, 0.39 -- sample window, the ~390 ms ping measured in Studio
local walk = R.allowedTravel(G, 16, W, PING)
local function cap(speed) return speed * (W + PING) * G.Slack end
local function j(d, base, budget, c, ux, uz) return R.judge(d, 0, base, budget, c, ux, uz) end -- travel along +X
-- walking fits, even at high ping; a 60-stud teleport does not
assert(16 * W <= walk, "walking must pass")
assert(not (j(60, walk, 0, 0)), "a 60-stud teleport must fail while walking")
-- Iron dash (client-steered, no direction): 170 studs/s for 0.3 s = 51 studs (+ ~8 of carry)
local budget = R.boostBudget(G, 170, 0.3)
local ok, left = j(51 + 8, walk, budget, cap(170))
assert(ok, "Iron dash must pass")
assert(not (j(51 + 60, walk, budget, cap(170))), "dash + teleport in one window must fail")
assert(not (j(60, walk, left, cap(170))), "teleport right after a dash must fail (budget spent)")
local ok1, l1 = j(30, walk, budget, cap(170))
assert(ok1 and (j(29, walk, l1, cap(170))), "a dash spanning two windows must pass")
-- Thor flight (34 studs/s for 2.5 s) over five windows passes
local b, all = R.boostBudget(G, 34, 2.5), true
for _ = 1, 5 do local o; o, b = j(34 * W, walk, b, cap(34)); all = all and o end
assert(all, "Thor flight must pass")
-- lag switch: a faked 1 s ping is trusted only up to MaxPing
assert(R.ping(G, 1.0) == 0.5 and R.ping(G, 0.2) == 0.2, "ping is capped at MaxPing")
assert(not (j(16 * 4 * W, R.allowedTravel(G, 16, W, R.ping(G, 1.0)), 0, 0)), "4x walk speed must fail even with a faked 1 s ping")
-- Hulk max leap: budget its real airtime, not the 6 s cap
local air = R.airtime(0.12, 95, 196.2)
assert(air > 1.19 and air < 2, "leap airtime ~1.2-1.7 s, got " .. air)
local leap = R.boostBudget(G, 60, air)
assert(leap < R.boostBudget(G, 60, 6) / 3, "leap budget far below the 6 s cap")
-- DIRECTED moves (server knows the direction, here +X): along passes, sideways/backwards jumps cannot use the budget
assert(j(60 * 1.2, walk, leap, cap(60) * 3, 1, 0), "a real leap along its direction must pass")
assert(not (R.judge(0, 60, walk, leap, cap(60) * 3, 1, 0)), "a 60-stud jump sideways to a leap must fail")
assert(not (j(-60, walk, leap, cap(60) * 3, 1, 0)), "a 60-stud jump backwards from a leap must fail")
assert(R.judge(60, 12, walk, leap, cap(60) * 3, 1, 0), "a leap with a little sideways drift (walk-sized) passes")
-- web swing toward an anchor 80 studs away along +X at 95 studs/s
local swing = R.boostBudget(G, 95, 80 / 95)
local s1, sl = j(47, walk, swing, cap(95), 1, 0)
assert(s1 and (j(33, walk, sl, cap(95), 1, 0)), "reeling to the anchor over two windows passes")
assert(not (R.judge(0, 50, walk, swing, cap(95), 1, 0)), "moving at swing speed AWAY from the line fails")
print("MoveRules spec passed")
