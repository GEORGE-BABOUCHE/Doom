-- run: luau tests/Doombot/SpawnScheduler.spec.luau
local S = require("../../src/ServerScriptService/Services/DoombotService/SpawnScheduler")
local function run(fps: number, seconds: number)
	local s, total = S.new(), 0
	for _ = 1, math.floor(fps * seconds) do total += S.step(s, 1 / fps, 10, total, 1e9) end
	return total
end
assert(run(30, 100.5) == 10 and run(144, 100.5) == 10 and run(60, 100.5) == 10, "1 per 10s at any fps")
local s = S.new()
assert(S.step(s, 100, 10, 0, 3) == 3, "cap limits the burst")
assert(S.step(s, 100, 10, 3, 3) == 0 and s.acc == 0, "at cap: nothing, no banking")
assert(S.step(s, 5, 10, 0, 3) == 0, "not yet")
print("SpawnScheduler OK")
