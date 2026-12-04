# Step 1 — Core Architecture
Back to [[00-MASTER-PLAN]] · Next: [[02-STEP-combat]]

**Status:** Complete (lean version) — see "As built" below. Not run in Studio.

## Goal
A compile-clean skeleton: services, networking channels, configs and shared types that every later step plugs into. No gameplay.

## Task Breakdown
1. **Audit existing code** — read `loader.server.luau`, `GameService`, `QuickNet/init.luau` (register/send/listen API), `Client/Loader.luau`, `initiator.client.luau`. Record the real QuickNet API in this file before designing wrappers (don't assume signatures).
2. **Decide RoundService vs GameService** — recommended: rename/evolve `GameService` in Step 5; for now create stubs only for new services.
3. **Service framework** — `ServiceLoader` that requires each service folder, calls `Init()` for all, then `Start()` for all, in declared order; errors isolated with `pcall` + clear log.
4. **Service stubs** (each: `Init`, `Start`, typed public API placeholder): `CombatService`, `DoomService`, `HeroService`, `DoombotService`, `VoxelService`, `EconomyService`, `RoundService`(alias to GameService decision), `RoleService`, `AntiCheatService`.
5. **QuickNet channels** — extend `NetWorkEvents.luau` with groups `Combat`, `Doom`, `Voxel`, `Economy`, `Round`, plus a `Debug.Ping` event. Define payload types in shared `Types.luau`.
6. **AntiCheatService core** — per-player token-bucket rate limiter (`allow(player, key, perSec, burst)`), shared validators (`isAlive`, `inPhase`, `hasRole`, `withinRange`, `speedSane`). Cleanup on `PlayerRemoving`.
7. **Config modules** in `Modules/Shared/Config/`: `Combat`, `Voxel`, `Doombot`, `Round`, `Economy` — seeded with GDD §7 proposals, each value commented "proposal".
8. **Shared types** — `Types.luau`: `Role`, `RoundPhase`, `BodyPart`, `InjuryState`, `DamageEvent`, etc.
9. **Client bootstrap** — `Client/Loader.luau` loads controller stubs (`CombatController`, `VoxelRenderer`, `RoundController`).
10. **Tick driver** — single server `Heartbeat` dispatcher services subscribe to with `dt` (avoids many connections).

## Files / Modules to Create
```
src/ServerScriptService/Services/{Combat,Doom,Hero,Doombot,Voxel,Economy,Role,AntiCheat}Service/init.luau
src/ServerScriptService/Modules/ServiceLoader.luau
src/ServerScriptService/Modules/TickDriver.luau
src/ServerScriptService/Services/AntiCheatService/{RateLimiter,Validators}.luau
src/ReplicatedStorage/Modules/Shared/Types.luau
src/ReplicatedStorage/Modules/Shared/Config/{Combat,Voxel,Doombot,Round,Economy}.luau
src/ReplicatedStorage/NetWorking/NetWorkEvents.luau   (extend)
src/ReplicatedStorage/Modules/Client/{CombatController,VoxelRenderer,RoundController}.luau (stubs)
```

## Architecture Notes
- **Server-authoritative:** services never expose a "trust me" setter to clients; only validated QuickNet handlers call service APIs.
- **QuickNet:** all handlers go through one helper `bind(event, validatorFn, handlerFn)` so no handler can skip AntiCheat.
- **dt:** `TickDriver` passes `dt` to `service:Tick(dt)`; services needing timers accumulate dt (or use `EasyTimer` for coarse timers).
- **Anti-cheat:** rate limits keyed per player per event; defaults from config; exceeding N violations → log + kick hook (disabled by default).
- Use `trove` for connection cleanup in every service.

## Acceptance Criteria
- [ ] Server starts; log shows every service Init → Start in order, zero errors.
- [ ] One failing service doesn't crash the others (isolated pcall).
- [ ] `Debug.Ping` round-trips on all 5 channels client→server→client.
- [ ] Spamming a ping 100×/s is throttled by the rate limiter.
- [ ] `--!strict` passes on all new modules (selene/luau-analyze clean).
- [ ] Configs contain every GDD §7 value; no magic numbers elsewhere.
- [ ] Layout deviations from CLAUDE.md documented (done in master plan); CLAUDE.md update proposed to user.

## As built (ultra-lean, deviations from the plan above)
- QuickNet already has per-event rate limiting (`Config.DefaultRateLimit` 60/s, per-event override) → **no custom RateLimiter**.
- No empty service stubs: `ServiceLoader` auto-loads every module in `Services/` (Init → Start → one Heartbeat `Tick(dt)`); each later step just adds its service folder.
- One `Modules/Shared/Config.luau` (GDD §7 values) instead of five files; `Types.luau` holds only the shared enums.
- `AntiCheatService` = pure validators (`validVector`, `validDirection`, `withinRange`); `isAlive/inPhase/hasRole` come with Steps 2/5.
- Channels are added per step; only `Debug.Ping/Pong` exist. `GameService` still uses its old `start()` on a spawned thread until Step 5.
- Not verified: Studio boot and Ping round-trip (no client Ping caller written; no Studio here).
