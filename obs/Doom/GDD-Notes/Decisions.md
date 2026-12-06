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
- **Flight fuel drain halved (2026-12-05):** Doom `Fuel.FlightDrain` and Iron Man `Flight.Drain` 20 -> 10 per s (10 s of flight on a full tank). Both in `Shared/Config.luau`.
- **Doombot fallback spawn (2026-12-05):** `Doombot.FallbackSpawn` = Doom's spawn (0,5,-125); the old (0,5,-140) was inside a castle wall. Still a placeholder until DoomHatches-tagged hatches are placed.
- **Ragdoll/launch rows (2026-12-05, defaults, veto welcome):** hero sources (Hulk leap landing, Bifrost) ragdoll Doombots only; Doom keeps his stagger. "Doom Overload punch" = the 3rd combo punch during Overload. "Laser sustained" not wired until "sustained" is defined. Knockback studs = the airborne arc; bodies slide further on flat ground.
- **Map destructibility (2026-12-05, user):** everything is destructible except the lowest floor (plateau / catacomb floor), the survivor spawn rock and the bridge (+ bridgehead). Overrides the GDD's "bedrock floor" (now only the plateau) and "indestructible iron tower frames".
- **Map size (2026-12-05, user):** the concept images beat the GDD 450x450: the castle is ~456 x 640 to fit the reference throne room and catacombs.
- **Heroes are locked until bought (2026-12-05):** GDD 15 prices (Captain 1000 ... Iron 3000). Testing: admin "+5000 Cash" or `hero|X` (force pick). Trial tickets not built yet.
