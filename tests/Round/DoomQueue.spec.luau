-- run: luau tests/Round/DoomQueue.spec.luau
local Q = require("../../src/ReplicatedStorage/Modules/Shared/DoomQueue")
-- new-player boost: 2x for rounds 1-3, tapering over rounds 4-6, then 1x
assert(Q.newPlayerMult(0) == 2 and Q.newPlayerMult(2) == 2)
assert(Q.newPlayerMult(3) == 1.75 and Q.newPlayerMult(4) == 1.5 and Q.newPlayerMult(5) == 1.25 and Q.newPlayerMult(6) == 1 and Q.newPlayerMult(50) == 1)
-- weight grows with priority, never below 1x of a fresh veteran
assert(Q.weight(0, 10) == 1 and Q.weight(4, 10) == 5 and Q.weight(0, 0) == 2 and Q.weight(-3, 10) == 1)
-- weighted pick covers the whole range in order
local e = { { key = "a", weight = 1 }, { key = "b", weight = 3 } }
assert(Q.pick(e, 0) == "a" and Q.pick(e, 0.24) == "a" and Q.pick(e, 0.26) == "b" and Q.pick(e, 0.999) == "b")
assert(Q.pick({}, 0.5) == nil)
local c = Q.chances(e); assert(c.a == 25 and c.b == 75)
-- fairness: a player not picked for many rounds becomes very likely; 10k draws match the weights
local hits = 0
local seed = 12345
local function rand() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
for _ = 1, 10000 do if Q.pick(e, rand()) == "b" then hits += 1 end end
assert(hits > 7200 and hits < 7800, "draws follow the weights: " .. hits)
print("DoomQueue OK")
