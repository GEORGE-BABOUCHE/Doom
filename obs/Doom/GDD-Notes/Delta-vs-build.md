# What exists vs the Complete GDD (as of 2026-12-03)
> STATUS 2026-12-03 (end): rows marked REPLACE/ADAPT for combat, round flow, Doom kit, soldier kit, inputs and HUD are now DONE in the new design (see [[Combat]], [[Rounds]], [[Inputs]]). Still missing: Doombot conversion, heroes, medical items/downed/revive, economy, FTUE, real map, voxel octree/greedy meshing.
The code (Steps 1-5 + MVP) was built against the OLD v0.4 GDD. Legend: KEEP = reusable as is, ADAPT = reuse with changes, REPLACE = contradicts the GDD.

| Area | Built | Verdict | Why |
|---|---|---|---|
| Service loader, Init/Start/Tick, Config, Types | `ServiceLoader`, `Config.luau` | KEEP | matches GDD 23/28 intent; add `ServiceRegistry` rule and Config split later |
| QuickNet events, rate limits | grouped events | ADAPT | GDD wants a `NetWrapper`, channels Combat/Doom/Hero/Doombot/Economy/Voxel/Tutorial |
| Hit pipeline (client intent -> server raycast -> part -> damage), EasyCast | `CombatService.onFire` | KEEP | still the right model; needs ammo/reload, spread, real values |
| Rifle numbers | 20 dmg, 8/s | REPLACE | GDD: 14 dmg, 9/s, 30 mag, 2.0 s reload |
| Limb state machine (Healthy->Severed by damage thresholds), blood drain 1 HP/s | `LimbHealth` | REPLACE | GDD uses bleed TIERS (Light/Moderate/Severe with drain + auto-clot timers) and attack-triggered limb injuries/limb loss, not damage thresholds |
| Locational multipliers 2.0/1.0/0.8 | `Config.Damage` | REPLACE | not in the Complete GDD |
| Hero 100 HP | `Config.Hero.Hp` | UNKNOWN | no soldier/hero HP in the GDD |
| Boss = a player character, 5000 HP, +25%/hero | `RoundService.registerBoss` | REPLACE | Doom HP base undefined; scaling table is +15/30/45% at 3/4/5 heroes + shield/fuel/Overload bonuses |
| Doom abilities Aoe + Summon, keys Q/E | `DoomService` | REPLACE | GDD: Laser, Blast, Chains, Shield, X-ray, Overload, Overdrive/Flight + fuel, punch combo |
| Wave-spawned AI Doombots (cap 30, 1 per 10 s) | `DoombotService` | REPLACE | GDD: player-controlled conversion of eliminated players, cap 6, 8 s countdown, 12 s rebuild, 4-ability kit, AI only as fallback. (Pathing/brain code is reusable for the AI fallback and for FTUE bots.) |
| Round loop Lobby/Prep/Combat/Resolution/Rewards, win by timer/wipe/core | `RoundService` + `Phases` | ADAPT | GDD: Lobby, Intermission, Battle, Escalation, Final, Rewards; Survivors win by DEFEATING Doom (no timer win stated); Doom wins by wipe or "survival objective" (undefined) |
| Role = random rotate | `assignRoles` | REPLACE | GDD: priority/chance system, new-player 2x, hero cap table, hero selection at intermission |
| Voxel grid: tagged Parts -> 4-stud anchored cube Parts, budgeted removal, reset | `VoxelService` | ADAPT | 4x4x4 matches; GDD adds octree subdivision on impact, greedy meshing, part pooling, fixed-timestep physics, mobile benchmark |
| Client debris | `VoxelRenderer` 150 chunks, 3 s | ADAPT | GDD: 60-80 chunks, 4-5 s fade |
| Void kill by Y | `Config.Voxel.VoidY=-50` | ADAPT | GDD: 20 studs below lowest walkable floor; also starts Doombot conversion |
| Castle | 5-box placeholder | REPLACE | GDD: 450x450 Doom's Castle with courtyard, great hall, ramparts/towers, catacombs, bedrock floor |
| Anti-cheat validators + rate limits | `AntiCheatService` | ADAPT | add suspicion score, ping adjust, silent rejection, position/speed sampling, server-side ammo/fuel/cooldown tracking |
| HUD/banner/timer | placeholder | ADAPT | GDD 17: mobile-first, Doom HUD (fuel, Overload), Doombot HUD |
| Admin test panel (Step 0, untested) | `AdminService`, `AdminPanel` | ADAPT | still useful; its commands (Hero/DoomLord role, bots, hp) must follow the new roles |
| Economy, heroes, medical, slide, explosives, revive, FTUE, quests, battle pass, trials, ragdoll, Overload, executions | none | MISSING | |
