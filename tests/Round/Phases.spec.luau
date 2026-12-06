-- run: luau tests/Round/Phases.spec.luau
local P = require("../../src/ServerScriptService/Services/RoundService/Phases")
local cfg = { MinPlayers = 2, LobbySeconds = 15, PrepSeconds = 45, CombatSeconds = 600, ConclusionSeconds = 10, RewardsSeconds = 5 }
local function ctx(o) local c = { timeLeft = 100, doomEver = true, doomAlive = true, survivorsEver = true, survivorsAlive = 3 }; for k, v in o do c[k] = v end; return c end
assert(P.winner(ctx({})) == nil)
assert(P.winner(ctx({ doomAlive = false })) == "Survivors", "Doom defeated")
assert(P.winner(ctx({ survivorsAlive = 0 })) == "Doom", "all survivors eliminated")
assert(P.winner(ctx({ timeLeft = 0 })) == "Draw", "timer = draw (GDD undefined)")
assert(P.winner(ctx({ doomAlive = false, survivorsAlive = 0 })) == "Draw", "both gone")
assert(P.winner(ctx({ doomEver = false, doomAlive = false })) == nil, "no Doom yet: Survivors cannot win")
assert(P.winner(ctx({ survivorsEver = false, survivorsAlive = 0 })) == nil, "no survivors yet: Doom cannot win")
assert(P.winner(ctx({ doomEver = false, doomAlive = false, survivorsEver = false, survivorsAlive = 0, timeLeft = 5 })) == nil)
assert(P.next("Lobby", 20, cfg, 1) == nil and P.next("Lobby", 0, cfg, 2) == nil and P.next("Lobby", 15, cfg, 2) == "Prep", "lobby wait, then Prep")
assert(P.next("Prep", 10, cfg, 2) == nil and P.next("Prep", 45, cfg, 2) == "Combat" and P.next("Prep", 10, cfg, 1) == "Lobby")
assert(P.next("Combat", 999, cfg, 2) == nil and P.next("Combat", 5, cfg, 2, "Doom") == "Resolution")
assert(P.next("Resolution", 10, cfg, 2) == "Rewards" and P.next("Rewards", 5, cfg, 2) == "Lobby")
local phase, el, rounds = "Lobby", 0, 0
for _ = 1, 100000 do
	el += 0.1
	local w = phase == "Combat" and (el >= 3 and "Survivors" or nil) or nil
	local n = P.next(phase, el, cfg, 2, w)
	if n then if n == "Lobby" then rounds += 1 end; phase, el = n, 0 end
	if rounds == 3 then break end
end
assert(rounds == 3, "3 consecutive rounds")
print("Phases OK")
