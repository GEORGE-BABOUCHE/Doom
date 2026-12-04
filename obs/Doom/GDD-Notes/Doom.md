# Doom, The Sovereign (GDD 8)
Walking weapon of mass destruction. Chosen by the priority system (see [[Match-Roles]]).

## Movement (shared 100-unit Booster Fuel)
- Normal walk: no fuel, no destruction.
- **Overdrive (run):** high ground speed, destroys objects on contact, 12 fuel/s (~8.3 s), stops at 0.
- **Flight:** full aerial, destroys objects on contact, 20 fuel/s (5 s continuous).
- **Fuel regen:** after 1.5 s grounded delay: 14/s walking, 22/s standing.
- Invisible flight ceiling ~220 studs (map).

## Abilities
| Ability | Effect | Cooldown |
|---|---|---|
| Laser Beam | continuous aimed, slow rotation (dodge windows), 90 DPS (18 per 0.2 s) for 3.5 s, carves voxels, Severe bleed | 14 s |
| Energy Blast | expanding sphere on Doom: 65 inner / 35 outer, destroys structures, Moderate bleed | 16 s |
| Arcane Chains | immobilize + pull hero toward Doom, interrupt abilities; chains have 80 HP to break | 15 s |
| Energy Shield | barrier absorbs 450 base (scales with 3+ heroes); Doom cannot attack while it is up | 18 s after break |
| X-ray Vision | reveals survivors through walls for 6 s | 16 s |
| Robot Conversion | automatic via elimination system (no button) | - |

- **Overload (ultimate):** meter to 100 Energy: +2 per Soldier hit, +4 per Hero hit, +15 per elimination, +1 per voxel cluster broken, +1 per Doombot hit. Active 15 s: +30% ability dmg, +25% Blast radius, 30% less fuel drain, stun resistance.
- **Melee:** M1 punch combo 30/30/45, 0.5 s swing; 3rd hit = Moderate bleed. Attacking a downed/critical hero can trigger a 1-2 s **Cinematic Execution** (finisher animation, camera transition, shake).
- Ragdoll/launch values: see [[Destruction-Map]].
- Doom base HP number is NOT in the GDD (only scaling bonuses): see [[Open-Decisions]].
