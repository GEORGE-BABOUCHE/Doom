# Step 7 — Polish
Back to [[00-MASTER-PLAN]] · Prev: [[06-STEP-economy]]

**Status:** Superseded by Phase P7 in [[00-MASTER-PLAN]] (not started; content below still valid).

## Goal
Ship-quality UI, VFX, SFX, tuned balance, and a performance/security pass across all systems.

## Task Breakdown
1. **HUD (Fusion)** — Hero: health, 6-part limb/injury diagram, blood-loss indicator, ability cooldowns, ammo; Doom Lord: boss bar, ability bar, bot count; shared: round phase banner, countdown, castle-core health, objective hints.
2. **Menus** — role/class select (lobby), loadout, post-round reward summary, shop/cosmetics, progression. Use `Icon` package for topbar; responsive scaling (see roblox-ui skill).
3. **VFX** (via `VfxManager`) — hit markers, blood/injury effects (tasteful, toggleable), voxel debris & dust, ability telegraphs (AoE ground indicators), void-edge effects. Particle/debris budgets per client quality level.
4. **SFX/music** — SoundService groups (SFX/Music/UI), per-phase music, positional combat audio, destruction rumble, low-health heartbeat.
5. **Camera/feel** — screen shake on explosions (dt-based), hit stop/flinch, injury movement penalties readable to the player.
6. **Spectator/elimination flow** — spectate teammates, bot-farming mode UX (per Step 4 decision).
7. **Balance pass** — playtest each GDD §7 proposal; log results in `obs/Doom/Plans/balance-log.md`; update `Config/*` and then the GDD (mark values final).
8. **Performance pass** — profile (MicroProfiler): server Heartbeat budget, QuickNet bandwidth per client, voxel deltas, bot AI; memory flat across 3+ rounds; connection-leak audit (`trove` use); mobile-device test; `StreamingEnabled` evaluation for the castle.
9. **Security/anti-cheat review** — run `roblox-dev:roblox-reviewer` over all handlers; checklist: every QuickNet handler uses `bind` with validators; exploit playtest (fake fire, fake ability, fake purchase, teleport).
10. **Telemetry/logging** — AntiCheat violation counts, round stats, error reporting.
11. **QA tooling** — gated cheat commands (studio/admin only) for forcing phases, spawning bots, granting coins.
12. **Docs** — update GDD (resolve open questions), CLAUDE.md folder structure to match repo, plan statuses.

## Files / Modules
```
Modules/Client/UI/{Hud,LimbDiagram,BossBar,RoundBanner,RewardSummary,Shop,RoleSelect}.luau
Modules/Shared/VfxManager.luau          (extend)
Modules/Client/{AudioController,CameraFx}.luau
Services/AntiCheatService/Telemetry.luau
Services/DebugService/Commands.luau     (gated)
obs/Doom/Plans/balance-log.md
```

## Architecture Notes
- **Server-authoritative:** UI/VFX/SFX are client-side presentation only, driven by server state; none of it can affect outcomes.
- **QuickNet:** audit bandwidth; coalesce state syncs; use unreliable events for purely cosmetic effects where QuickNet supports it.
- **dt:** all tweens/shakes/effects frame-rate independent.
- **Anti-cheat:** final pass — nothing important trusted from clients; debug commands unavailable in production servers.

## Acceptance Criteria
- [ ] All GDD §7 values playtested and finalized (or documented as changed) in config + GDD.
- [ ] HUD/menus work at phone, tablet and desktop resolutions.
- [ ] Server average Heartbeat within budget with full 7 players + 100 bots + active destruction.
- [ ] Per-client QuickNet bandwidth within target during peak combat.
- [ ] Memory and connection counts flat across 3 consecutive rounds.
- [ ] `roblox-reviewer` audit has zero high-severity findings; exploit playtest checklist passes.
- [ ] Debug/cheat tooling disabled outside Studio/allowlisted admins.
