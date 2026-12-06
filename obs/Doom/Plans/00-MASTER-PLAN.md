# 00 — MASTER PLAN v4 (from the Complete GDD v1.0)
Requirements live in [[00-Index]] (GDD-Notes, one file per topic). What already exists and what must be replaced: [[Delta-vs-build]]. This plan follows the GDD's own build order (its section 30). No code in this file. Old plans 01-07 and MVP.md describe the superseded v0.4 design; keep for history only.

## Rules that apply to every phase (GDD 23-28)
Server-authoritative, client sends intent only · QuickNet through a `NetWrapper`, channels Combat/Doom/Hero/Doombot/Economy/Voxel/Tutorial · all timers/cooldowns/fuel/bleed use `dt`, server clock for cooldowns · Trove cleanup · services talk to each other through a `ServiceRegistry` · Config modules have zero dependencies · every payload validated, suspicion score instead of instant kicks.
Each phase ends with: tested in Studio (use the admin panel for solo), notes updated in `GDD-Notes`/`Notes`, log written.

## Phase 0 — Foundations (small, do first)
1. Finish and test the solo admin panel, then re-target its commands to the new roles (Doom, Soldier, Hero, Doombot).
2. Add the `NetWrapper`, the channel split, the `ServiceRegistry`, and Trove/Shake to the project (check what's already in Packages).
3. Move all numbers into Config modules exactly as the GDD states them (rifle 14/9/30/2.0, slide 0.6/4.5, explosive 90/10 studs/2 charges, medkit and bandage values, fuel, cooldowns, shield 450, Overload, Doombot kit).
4. Rewrite the old `Notes/` files so they describe the new design (or delete the ones that no longer apply).
*Done when:* panel works solo, config holds every GDD number, notes match the new GDD.

## Phase 1 — Core combat: Doom vs Soldiers (GDD priority 1)
1. **Doom as a player role** with a base HP (decision needed) and the punch combo 30/30/45, 0.5 s swing, 3rd hit = Moderate bleed.
2. **Soldier kit**: Assault Rifle with magazine, reload, spread; Tactical Slide; Explosive (2 charges or 18 s recharge); server tracks ammo and charges.
3. **Health/damage rebuild**: replace the old limb-threshold model with the GDD model (health + bleed tiers + limb injuries) — started in Phase 3, but the damage pipeline must already carry "bleed tier" and "limb" tags.
4. **Basic Doom abilities** wired with cooldowns: Laser Beam, Energy Blast (visual placeholders), server-validated.
5. Keep: hit validation pipeline, rate limits, HUD frame.
*Done when:* one Doom and several Soldiers can fight with real numbers, ammo/reload/slide/explosive work, abilities respect cooldowns.

## Phase 2 — Doom's identity + voxel destruction (GDD priority 2)
1. **Booster fuel**: 100 units; Overdrive 12/s, Flight 20/s, regen 14/s walking or 22/s standing after a 1.5 s grounded delay; flight ceiling ~220 studs; contextual run/flight input.
2. **Destruction by movement**: Overdrive and Flight destroy on contact; Laser carves; Blast destroys; reuse the current voxel service as the base.
3. **Voxel upgrade**: octree subdivision to 4x4x4, greedy meshing, part pooling, work spread across frames, fixed 1/60 s step; client debris 60-80 chunks fading in 4-5 s. **Mobile benchmark** early (GDD calls it a risk).
4. **Energy Shield** (450, blocks Doom's own attacks while up, 18 s after break), **Arcane Chains** (80 HP, pull, interrupt, Moderate bleed), **X-ray** (6 s reveal, 16 s cooldown).
5. **Overload** meter and 15 s ultimate with the energy sources listed in the GDD.
*Done when:* Doom can run, fly, carve a wall with the Laser, and Overload triggers; destruction holds frame rate on a mobile-class test.

## Phase 3 — Medical, injury, conversion (GDD priority 3)
1. **Bleed tiers** (Light/Moderate/Severe) with drain and auto-clot timers; limb injuries and limb loss with their effects; Medical Kit and Bandage (channel times, uses, interrupted by damage).
2. **Downed and revive** (4 s channel); one life per round rules (decision needed).
3. **Doombot conversion**: 8 s countdown after elimination, player-controlled Doombot, AI fallback, mid-round joiners enter as Standard Doombots, 12 s rebuild, cap 6, four hatch spawns.
4. **Doombot kit**: Limited Flight, X-ray, Small Beam, Healing with all guardrails; Standard 50 HP and Converted 65 HP.
5. Reuse the existing AI/pathing code for the fallback bots; drop the old wave spawner.
*Done when:* an eliminated player becomes a controllable Doombot after 8 s, bots rebuild and respect the cap, medical items work and are interruptible.

## Phase 4 — Heroes (GDD priority 4)
1. Hero selection at intermission; hero cap table by player count (1 hero per ~3 survivors); slot caps (Captain 2, others 1); duplicates allowed; non-stacking auras and stun guardrails.
2. Build heroes one at a time, simplest first: **Captain America**, then **Spider-Man**, **Hulk**, **Thor**, **Iron Man** (each: 1 passive, 4 abilities, 1 ultimate, single life). User decision 2026-12-04: real names kept (display strings in Config.Heroes).
3. **Doom scaling** by hero count (+15/30/45% HP, shield, fuel regen, Overload gain, stun immunity).
4. **Ragdoll and launch** table (durations and knockback by source), perimeter launch for instant elimination.
*Done when:* all five heroes are playable and the 3/4/5-hero Doom scaling works.

## Phase 5 — Map (needed from Phase 2 on, finished here)
Replace the placeholder with **Doom's Castle**: 450x450, towers 120-160 high, courtyard, Great Hall/Throne Room, ramparts + 3-4 watchtowers, catacombs; spawn points (Doom on Great Hall steps, survivors at the gatehouse/bridge, four Doombot hatches); destructible vs indestructible lists; bedrock floor; void kill zone 20 studs below the lowest walkable floor, starting conversion.
*Done when:* a full match can be played on the real map and every listed element behaves as the GDD states.

## Phase 6 — Match flow, roles, economy (GDD priority 6)
1. Round structure: Lobby, Intermission, Battle, Escalation, Final Confrontation, Rewards, Next Round (timers, respawn rules, survival objective are open decisions).
2. **Doom selection** by priority/chance (Murder-Mystery-2 style); new-player 2x weight for 3 rounds, decay over rounds 4-6.
3. **Economy**: shared currency, role-specific payouts (Survivor/Doom/Doombot), per-round caps, Hero unlocks and prices, server-only transactions with audit log, saving through the existing data package.
*Done when:* a full multi-round session rotates Doom fairly, pays out per the GDD tables, and saves progress.

## Phase 7 — Onboarding and live-ops (GDD priority 5)
Doom-first scripted FTUE match with trigger-based prompts, hero trial tickets (3/day), daily quests with streak bonus, battle pass (free + premium track, XP sources), monetization products (Cash Pass, queue boost/skip, skins, finishers). Mobile HUD for Doom and Doombot. Needs your Robux/product decisions.

## Phase 8 — Polish and release (GDD priority 7)
Voxel optimization pass, mobile HUD tuning, animations, cinematic executions, sound design, balance passes on every number marked "to be fine-tuned", playtests, anti-cheat hardening (position sampling, suspicion score, ping adjust).

## Decisions (answered 2026-12-03, see [[Decisions]])
Doom HP by playtest (Config placeholder) · dead players cannot be revived (downed can) · Doom wins only by eliminating all Survivors · must be testable with 1 player · hero names from Config · use range midpoints · **build Phase 1 and 2 first, nothing else until they feel good.**

## Progress (updated 2026-12-03, end of session)
- [~] 0 foundations: admin panel built + used (done); config holds GDD numbers (done); NetWrapper / ServiceRegistry / Trove / Shake deliberately skipped (do not change feel); old Notes rewritten (done)
- [x] 1 core combat (soldier kit, punch/Laser/Blast, flat damage, tiered bleed, arm/leg injuries) — verified solo
- [~] 2 Doom identity: fuel, Overdrive, Flight (double-tap jump), Shield, Chains (stun), X-ray, Overload built and verified solo. STILL TODO: octree subdivision, greedy meshing, part pooling, fixed-step physics, mobile benchmark, network-simulator test, chain/stun and wall pass-through with a real 2nd player
- [x] 3 medical + conversion · [x] 4 heroes (incl. ragdoll/launch 2026-12-05) · [ ] 5 map · [ ] 6 match flow + economy · [ ] 7 onboarding + live-ops · [ ] 8 polish
- Cross-cutting done: Input Action System with keyboard/gamepad/touch ([[Inputs]]), Feel pass (FOV, shake, hit marker, damage flash), touch buttons.
