# Current Task (end of session 2026-12-03)
**Read first:** this file, then only the note you need ([[HOW-IT-WORKS]] code notes, [[00-Index]] GDD notes). The **Complete GDD** (`GDD/Complete GDD.md`) is the source of truth; the user's overrides are in [[Decisions]]. Plan: [[00-MASTER-PLAN]] v4 (progress list at the bottom).

## State
Solo-playable Doom-vs-Soldiers prototype in Studio (placeholder cube arena). Built and verified with one player (scripts + real input): soldier kit, Doom full kit (punch, Laser, Blast, Chains-stun, Shield, X-ray, Overload, fuel, Overdrive, Flight by double-tap jump), hold/steer/release Slide (2.0 s cooldown), IAS inputs for keyboard/gamepad/touch, Feel pass, HUD, admin panel (ADMIN button / F2), AI soldiers + dummy Doom for solo tests. Details: [[Combat]], [[Inputs]], [[Rounds]].

## NOT verified / known gaps
- Anything with 2+ real players: chain stun pull-down on the victim's client, Doom wall pass-through under latency (use `rbx-network-simulator` skill), Doom role assignment, disconnect cases.
- Visual check of camera shake, damage flash, hit marker, slide/Overdrive FOV; real touch device and gamepad.
- Laser now starts where Doom faces (edited after the last test): re-test.
- Balance is all placeholder: Doom HP 10000 (3 AI soldiers kill him in about a minute), shield 450, soldier HP 100.
- Voxel tech is the MVP version (no octree/greedy meshing/pooling); not benchmarked on mobile.

## Next steps (suggested order)
1. User playtests Phase 1+2 and gives feel/balance feedback; tune `Config.luau`.
2. Network test of Doom movement + chain stun with the user's 2-player session; then voxel upgrade + mobile benchmark.
3. Phase 3: downed/revive (dead players cannot be revived), medkit/bandage, Doombot conversion (8 s, cap 6, 12 s rebuild, 4-ability kit, AI fallback; reuse `DoombotService` brain for the fallback).
4. Phase 4 heroes (names come from Config; IP concern: GDD names third-party characters) etc.

## Gotchas
[[Studio-testing]]: touch files for Argon, restart Play, use `AdminCmd` hook + `noend`, execute_luau modules are separate copies, keys via the real input tools.
