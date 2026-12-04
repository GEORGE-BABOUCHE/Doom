# Step 4 — Doombot AI
Back to [[00-MASTER-PLAN]] · Prev: [[03-STEP-voxel-destruction]] · Next: [[05-STEP-round-flow]]

**Status:** Complete (lean). Verified in Studio: spawns 1/s at test speed (and `tests/Doombot/SpawnScheduler.spec.luau` proves 1 per 10s at 30/60/144 fps), cap 30 enforced, bots path around/through the test castle, reach and kill a hero via `CombatService.damage`, `onKilled` fires exactly once per kill, void bots removed silently, `clear()` empties, AI Tick = 0.13ms avg / 1.4ms worst with 30 bots. NOT verified: 100-bot load, repath after voxel destruction (only time-throttled repath, no event), rifle-vs-bot real click (same path as the dummy test), phase gating (Step 5 must call `setActive`). Skipped: FSM module/Stunned state, ranged attacks, rig pooling, Doombot.luau config split, participation payout (Step 6, hook = `onKilled`). Open design question stays open: what eliminated players do to farm bots.

## Goal
Weak, farmable minions spawned by the boss in waves, that path to and attack Heroes, and feed participation rewards.

## Task Breakdown
1. **Doombot model/rig** — R6/R15 or simple rig with the 6 limb parts so `CombatService` limb logic applies; 50 HP; spawn from a template in ServerStorage.
2. **SpawnScheduler** — accumulates `dt`; spawns 1 per 10s (config), scaled by boss level; global cap + per-spawn-point cap; only during Combat phase; can be triggered additionally by the Doom Lord summon ability (Step 5).
3. **DoombotBrain (FSM)** — states: `Idle → Seek → Chase → Attack → Stunned/Crippled → Dead`. Target selection: nearest Hero in aggro range (config), re-evaluated at a low frequency (e.g. 4 Hz) not every frame.
4. **Movement** — `PathfindingService` with path caching/recompute throttling; fallback straight-line when close. Handle destroyed voxels (paths invalidated by `Voxel.Delta` → mark nearby bots for repath). Respect crippled legs (slower).
5. **Attacks** — basic melee (and optional ranged type) that calls `CombatService` through the same validated path as players (server-side hit check, cooldown by dt).
6. **Perf architecture** — one `DoombotService:Tick(dt)` iterating all bots with time-slicing (N bots per frame, round-robin); network ownership set to server (`SetNetworkOwner(nil)`); no per-bot Heartbeat connection.
7. **Void/cleanup** — bots fall into void → die silently; despawn on round end; pool/reuse rigs.
8. **Participation rewards** — on bot death emit `DoombotKilled(bot, killer)`; on Hero/Doomsday elimination, "eliminated players farm Doombots for currency" (GDD §2.1): eliminated Heroes get a spectator-farm mode? **Open design question — flag to user**; default: eliminated players earn coins for bot kills via a limited ghost/mini-role. Implement only the event hook now; payout in Step 6.
9. **Difficulty scaling** — spawn rate/HP multipliers from boss level & player count via config.
10. **Tests** — scheduler timing under variable dt, cap logic, FSM transitions (pure module).

## Files / Modules
```
Services/DoombotService/{init,SpawnScheduler,DoombotBrain,Pathing,Targeting}.luau
Modules/Shared/Config/Doombot.luau              (extend)
ServerStorage/Doombot template (Rojo/Studio-authored)
tests/Doombot/*.spec.luau
```

## Architecture Notes
- **Server-authoritative:** bots exist and think only on the server; clients just see replicated characters.
- **QuickNet:** minimal — optional `Doom.BotWaveStarted` for HUD; no per-bot traffic.
- **dt:** spawn timer, attack cooldowns, repath throttles all accumulate `dt`; time-slicing keeps cost bounded.
- **Anti-cheat:** clients cannot spawn or command bots; summon requests come only through DoomService with Doom Lord validation (Step 5).

## Acceptance Criteria
- [ ] Spawns 1 per 10s (config) at 30 and 144 FPS alike (dt-safe).
- [ ] Cap enforced; no spawns outside Combat phase.
- [ ] Bots chase and damage Heroes using the shared combat pipeline; limb damage applies to bots.
- [ ] 100 simultaneous bots keep server Heartbeat within budget (target < 6ms AI total).
- [ ] Bots repath after nearby voxel destruction; fall into void → removed.
- [ ] `DoombotKilled` event emitted exactly once per kill; no leaks after round end.
