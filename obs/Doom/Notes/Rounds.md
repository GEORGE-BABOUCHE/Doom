# Rounds and roles (current)
- `RoundService`: Lobby -> Prep -> Combat -> Resolution -> Rewards -> Lobby. Pure logic in `RoundService/Phases.luau` (spec `tests/Round/Phases.spec.luau`). Phase also on `workspace` attribute `Phase`; players have attribute `Role` ("Soldier"/"Doom").
- **Win:** Survivors win when Doom is dead; Doom wins when every Survivor (players AND AI soldiers) is eliminated; timer expiry = Draw (GDD undefined). A side that never existed cannot win/lose by default (`doomEver`/`survivorsEver` latches).
- Doom needs 2+ players (random, not the same player twice in a row; the GDD priority system is Phase 6). Solo = Soldier; use the admin panel to be Doom or to spawn a dummy Doom / AI soldiers.
- `Players.CharacterAutoLoads = false`: RoundService spawns each character, registers it (Doom: `Config.Doom`, Soldier: `Config.Soldier` + `SoldierService.refill`), positions it at `Config.Round.DoomSpawn` / `SurvivorSpawn`. Doom is `ScaleTo(Config.Doom.Scale)` and purple (placeholders).
- Replica token `GameServiceData` kept (state, startTime, timerDuration) for `TimerHandler`. `GamePlayGui` has `ResetOnSpawn=false`.
- Admin test hooks: `RoundService.force(phase)`, `.finish(who)`, `.setRole(player, role)`, workspace attr `DebugNoEnd` (admin toggle "Round cannot end").
