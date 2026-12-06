--!strict
-- Pure phase machine + win conditions (no Roblox deps) so they can be tested with the luau CLI.
export type RoundCfg = { MinPlayers: number, LobbySeconds: number, PrepSeconds: number, CombatSeconds: number, ConclusionSeconds: number, RewardsSeconds: number }
-- doomEver/survivorsEver latch true once any existed this Combat, so a missing side never wins by default.
export type WinCtx = { timeLeft: number, doomEver: boolean, doomAlive: boolean, survivorsEver: boolean, survivorsAlive: number }

local Phases = {}

-- GDD: Survivors win by defeating Doom; Doom wins by eliminating every Survivor. Timer expiry is undefined in the
-- GDD, so it is a "Draw" for now. Both sides gone at once is also a Draw.
function Phases.winner(c: WinCtx): string?
	local doomDead = c.doomEver and not c.doomAlive
	local survivorsDead = c.survivorsEver and c.survivorsAlive == 0
	if doomDead and survivorsDead then return "Draw" end
	if survivorsDead then return "Doom" end
	if doomDead then return "Survivors" end
	if c.timeLeft <= 0 then return "Draw" end
	return nil
end

-- Next phase, or nil to stay. `winner` is only read in Combat.
function Phases.next(phase: string, elapsed: number, cfg: RoundCfg, players: number, winner: string?): string?
	if phase == "Lobby" then
		if players >= cfg.MinPlayers and elapsed >= cfg.LobbySeconds then return "Prep" end -- intermission: everyone waits in the lobby
	elseif phase == "Prep" then
		if players < cfg.MinPlayers then return "Lobby" end
		if elapsed >= cfg.PrepSeconds then return "Combat" end
	elseif phase == "Combat" then
		if winner then return "Resolution" end
	elseif phase == "Resolution" then
		if elapsed >= cfg.ConclusionSeconds then return "Rewards" end
	elseif phase == "Rewards" then
		if elapsed >= cfg.RewardsSeconds then return "Lobby" end
	end
	return nil
end

return Phases
