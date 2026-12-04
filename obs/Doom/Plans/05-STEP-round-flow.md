# Step 5 — Round Flow
Back to [[00-MASTER-PLAN]] · Prev: [[04-STEP-doombot-ai]] · Next: [[06-STEP-economy]]

**Status:** Complete (lean, solo-tested). Verified in Studio: 4+ consecutive rounds, timer win (Heroes), hero wipe win (DoomLord, once), core destroyed -> Resolution, Doom abilities (Hero rejected, Aoe breaks wall, cooldown blocks 2nd, caster unharmed, Summon spawns 5 bots), banner + timer UI. `tests/Round/Phases.spec.luau`. NOT verified: 2+ players (Doom Lord assignment/rotation, boss HP scaling, Doom Lord disconnect), boss-dead win, mid-round join UI. Skipped: Hero classes/loadouts, SingleTarget + Mobility abilities, prep-phase picks/zone confinement, lobby role queue, separate RoleService/HeroService. Open question for user: Hero class list and ability kit sign-off.

## Goal
Complete match loop: Lobby → Prep → Combat → Resolution → Rewards, with role assignment, the Doom Lord kit, Hero loadouts/respawn, and all win conditions.

## Task Breakdown
1. **Evolve `GameService` into RoundService** — keep existing `signal`, `Replica` global state, `EasyTimer`; replace ad-hoc states (`starting/Inter/play/end`) with GDD phases: `Lobby, Prep, Combat, Resolution, Rewards`. Replace `task.wait` polling loop (`GameService.start`) with event-driven `PlayerAdded/Removed` + `Tick(dt)`. Preserve the `Survival` game mode as a mode strategy if still wanted.
2. **Phase machine** — table of `{enter, tick(dt), exit, duration}`; Prep 30–60s, Combat 600s (config); phase end time replicated via Replica so clients compute countdown locally from server timestamp.
3. **Lobby/queue** — min players (reuse `Configuration.MinimumPlayers`), role preference queue (Hero class or Doom Lord), timeout/fallback.
4. **RoleService** — assign 1 Doom Lord (preference → random, fair rotation) + 4–6 Heroes; handle disconnects (Doom Lord leaves → Heroes win/abort; Hero leaves → continue).
5. **HeroService** — class table (data-driven; default 1 class until GDD defines more), loadout (primary weapon, secondary, ultimate), spawn points, respawn rules (config; default none in Combat).
6. **DoomService** — boss spawn + state, ability framework: `Ability{id, cooldown, cost?, validate, execute}`; 4 placeholder abilities: AoE (uses `VoxelService.damageSphere` + `CombatService.applyRadial`), single-target, mobility (server-validated teleport/dash with bounds), summon (calls `DoombotService`). Boss HP = 5000 scaled by Hero count.
7. **WinConditions** — pure checker run on events: Heroes win = timer expires OR boss dead; Doom Lord wins = all Heroes eliminated OR `CoreDestroyed`. First true wins; idempotent `endRound(result)`.
8. **Resolution/Rewards** — freeze combat, show result, emit `RoundEnded(result, stats)` for EconomyService; cleanup (bots, voxel reset, loadouts, boss), then back to Lobby.
9. **Prep-phase actions** — Doom Lord picks spawn/abilities (validated against allowed list); Heroes position within prep zone (confine via server check).
10. **Client `RoundController`** — phase banner, timer from replicated end timestamp, role UI hooks (Fusion UI done in Step 7).
11. **Soak tests** — simulate 3+ consecutive rounds with bots as players if possible.

## Files / Modules
```
Services/GameService/ (→ RoundService)  {init,Phases,WinConditions,Modes/Survival}.luau
Services/RoleService/init.luau
Services/HeroService/{init,Classes,Loadouts}.luau
Services/DoomService/{init,BossState}.luau + Abilities/{Aoe,SingleTarget,Mobility,Summon}.luau
Modules/Shared/Config/{Round,Abilities,Classes}.luau
Modules/Client/RoundController.luau
NetWorking/NetWorkEvents.luau   (Round.PhaseChanged, Round.Result, Doom.UseAbility, Doom.PickPrep, Hero.SelectClass)
```

## Architecture Notes
- **Server-authoritative:** round state, roles, timers, win checks only on server; clients display via Replica/QuickNet.
- **QuickNet:** `Doom.UseAbility {abilityId, targetPos?}` client intent only; `Round.PhaseChanged` server broadcast.
- **dt:** phase timers accumulate `dt` (or use absolute server `workspace:GetServerTimeNow()` deadlines); no `wait()`.
- **Anti-cheat:** ability use validated for role=DoomLord, phase=Combat, cooldown, target within max range & map bounds, rate limit; class selection validated against unlocked classes (Step 6); phase-gated handlers via AntiCheat validators.

## Acceptance Criteria
- [ ] Full loop runs ≥3 consecutive rounds without errors or leaked Instances/connections.
- [ ] Each win condition (timer, boss dead, all Heroes dead, core destroyed) ends the round with the correct winner exactly once.
- [ ] Doom Lord/Hero disconnect cases handled gracefully.
- [ ] Abilities rejected when on cooldown, wrong role, wrong phase, or out of range.
- [ ] Boss HP scales with player count; Hero loadout applied at Combat start.
- [ ] Clients show correct phase/timer after joining mid-round.
- [ ] Open question flagged to user: Hero class list & ability kit sign-off before content work.
