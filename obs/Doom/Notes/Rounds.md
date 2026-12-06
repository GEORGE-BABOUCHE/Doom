# Rounds and roles (current)
- `RoundService`: Lobby -> Prep -> Combat -> Resolution -> Rewards -> Lobby. Pure logic in `RoundService/Phases.luau` (spec `tests/Round/Phases.spec.luau`). Phase also on `workspace` attribute `Phase`; players have attribute `Role` ("Soldier"/"Doom").
- **Win:** Survivors win when Doom is dead; Doom wins when every Survivor (players AND AI soldiers) is eliminated; timer expiry = Draw (GDD undefined). A side that never existed cannot win/lose by default (`doomEver`/`survivorsEver` latches).
- Doom needs 2+ players (random, not the same player twice in a row; the GDD priority system is Phase 6). Solo = Soldier; use the admin panel to be Doom or to spawn a dummy Doom / AI soldiers.
- `Players.CharacterAutoLoads = false`: RoundService spawns each character, registers it (Doom: `Config.Doom`, Soldier: `Config.Soldier` + `SoldierService.refill`), positions it at `Config.Round.DoomSpawn` / `SurvivorSpawn`. Doom is `ScaleTo(Config.Doom.Scale)` and purple (placeholders).
- Replica token `GameServiceData` kept (state, startTime, timerDuration) for `TimerHandler`. `GamePlayGui` has `ResetOnSpawn=false`.
- Admin test hooks: `RoundService.force(phase)`, `.finish(who)`, `.setRole(player, role)`, workspace attr `DebugNoEnd` (admin toggle "Round cannot end").

## Lobby + deaths (2026-12-05)
- `workspace.Lobby` (saved in the place, Persistent streaming, NOT destructible): a small hall at (0, 420, 900), above the flight ceiling, spawn = the SpawnLocation tagged `LobbySpawn`. `Config.Lobby` (fallback spawn, DeathCam 3 s, CorpseLinger 2 s).
- Lobby characters are not combatants (Role "Lobby"; no input context; SoldierService/Medical/Hero/Doom/Doombot remotes all require a live registered unit).
- Lobby phase now waits `Round.LobbySeconds` (15) before Prep (Phases.next + spec). Everyone spawns in the lobby then.
- Deaths outside Prep: after DeathCam the body is detached (`keepCorpse`: `player.Character = nil`, parked in `workspace.Corpses`) so the ConvertFx drone keeps working on it, and the player goes to the lobby; Doombot conversion spawns from there (streams the hatch first). Corpses are destroyed CorpseLinger after ConvertAt clears; the folder is cleared each Lobby phase. Combat joiners wait in the lobby until conversion.
- Streaming is ON: far teleports call `RequestStreamAroundAsync` first (RoundService.streamTo, ConversionService).
- AI soldiers (BotService.spawnAround) find real floor round Doom (rings, ray down, clearance box) instead of the old test-castle clamp. Doombot AggroRange 150 -> 600 (map-wide; hatches are far from the courtyard).

## First-time experience / tutorial (GDD 18, 2026-12-05) - `TutorialService` + client `TutorialPrompts`
- **Live flow:** a public-server join whose saved data says `TutorialDone = false` AND `Stats.Rounds == 0` (`EconomyService.needsTutorial`) is teleported (`TeleportOptions.ShouldReserveServer`, TeleportData `{Tutorial = true}`) to its own reserved server. That server sees the flag (reserved = `PrivateServerId ~= ""` and `PrivateServerOwnerId == 0`) and calls `TutorialService.run()`. After the round ends: `finishTutorial` sets TutorialDone, then a teleport to a public server after ConclusionSeconds. Teleport failure = warn and keep playing.
- **run():** forces Lobby if mid-round (roles are only assigned when Prep starts), sets `workspace.Tutorial`, forces Combat. `RoundService.assignRoles` makes the lone player Doom when Tutorial is set. Doom character gets `God` (cannot lose). Waves: `Config.Tutorial.Wave` (3) AI Soldiers at Combat start, the next wave when 1 is left (so the round does not end between waves), `Waves` = 2. Killing them all = normal Doom win (kill + wipe payouts = first currency). Hud banner: "YOU DEFEATED THE SURVIVORS". Entering Lobby clears the Tutorial state (Studio).
- **Prompts:** `Config.Tutorial.Prompts` (At seconds after Combat, Doom action, text with `{key}`); key text follows the last input device (touch label / pad button / keyboard). Shown for PromptSeconds (3) or until the action is pressed; skipped if already used. The client starts the timeline on Phase OR Tutorial change (they replicate in either order: Phase came first in testing).
- **Studio:** admin "Run first-time tutorial" (`tutorial`). Teleports never run in Studio.
- Verified in Play: role Doom + God, 3 bots then wave 2 at 1 left, prompts "Hold [Shift] to Overdrive" / "Aim and hold [Q]: Laser", win banner, +630 (6 kills + wipe + DoomSurvive quest), TutorialDone set, next Lobby back to normal. NOT verified: the real teleports (need a published place).
- shortcut: bots are plain AI Soldiers (no cover / revive / flee / escalation from GDD 18); prompts sit bottom-centre, not next to the input.

## Kill feed + round intro (2026-12-06)
- `NetWorkEvents.Round.Feed(killer, killerTeam, victim, victimTeam)`: RoundService fires it to all from `CombatService.onDied` (display names, hero name in brackets; killer "" when there is no credited killer or it was self-inflicted). Hud shows it top right under CASH: 5 pills max, newest first, Doom side (#C97BFF) vs Survivors (#7CC8FF), "💀", fade after 6 s. Downs are not in the feed (only deaths).
- Combat start: Hud big text "SURVIVE!" (green) or "HUNT THEM DOWN" (Doom, purple) for 2.2 s with a UIScale pop + "Slam" sound.
