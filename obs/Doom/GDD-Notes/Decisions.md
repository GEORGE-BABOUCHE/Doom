# Decisions made by the user (2026-12-03), override gaps in the GDD
1. **Doom base HP:** unknown, decided by playtesting. Use a Config placeholder (keep 5000 for now) and tune.
2. **Single life:** a dead hero/soldier cannot be revived. Revive only applies to DOWNED players (GDD 4 s channel).
3. **Doom wins only by eliminating every Survivor** (hero/soldier). No survival objective. Survivors win by defeating Doom.
4. **Testing size:** the game must be testable with ONE player (admin panel). Real multi-player tests are done by the user on request.
5. **Names:** hero display names come from Config (codenames possible). Do not hardcode the Marvel names in code.
6. **Ranged values** (e.g. 120-140 DPS): use midpoints. All "tune later" values: pick reasonable placeholders in Config.
7. **Scope:** make Phase 1 (core combat) and Phase 2 (Doom identity + voxels) feel good FIRST. Phases 3-8 wait.

## Later changes by the user (override the GDD)
- **Flight = double-tap JUMP** (works for Space, gamepad A, touch jump button via `JumpRequest`); hold jump/UP climbs, DOWN descends. Run (Shift) only does Overdrive. All inputs must work on PC, console and mobile.
- **Laser:** Doom moves slowly while it is on (x0.35) and turns his body at the beam's turn rate (45 deg/s).
- **Slide cooldown 2.0 s** (GDD says 4.5 s: too long in play).
- **Arcane Chains = STUN, not a grab:** target is rooted to the ground (no move/jump, abilities blocked), 3 s or until the chain (80 Hp) is shot free.
- **Hero names (2026-12-04):** keep the real names from the GDD (Iron Man, Thor, Captain America, Hulk, Spider-Man) as display strings. Code uses stable ids (`Captain`, `Spider`, `Hulk`, `Thor`, `Iron`); `Config.Heroes[id].Name` is the only place the name lives, so a rename (trademark risk on Roblox) is a one-table edit.
- **Heroes keep the Soldier loadout** (rifle, slide, medical) on top of the hero kit; hero keys are 1-4 + V (GDD silent, placeholder). Hero HP 150, ult charge 60 s: placeholders.
