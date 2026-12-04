# Doombots / automatic conversion (GDD 10)
Eliminated players and mid-round joiners keep playing as weak robotic units serving Doom (distraction + post-death currency loop). Players CONTROL them (AI only as fallback).
## Conversion
1. Soldier/Hero eliminated -> 8 s conversion countdown. 2. Spawns as Doombot; player may take direct control. 3. Disconnected/unresponsive within a short window -> AI control. 4. Mid-round joiners enter immediately as Standard Doombots, normal selection next round. 5. Destroyed Doombot rebuilds after 12 s cooldown; cap **6 active** at once.
- Doombot spawns: four concealed assembly hatches on castle walls/tower roofs (they drop in with Limited Flight).
- Types: **Standard** 50 HP (default kit); **Converted** Hero 65 HP (keeps visual traits + minor passive tweak, NOT the hero's abilities).
## Kit (scaled-down boss toolkit)
| Ability | Function | Guardrail |
|---|---|---|
| Limited Flight | short hover to flank | 40 fuel, 12/s drain, 8/s grounded regen, slower than Doom, no voxel destruction |
| X-ray | 4 s short-range scan, pings survivors for Doom | smaller radius, 18 s cooldown |
| Small Beam | 1.5 s narrow pulse, 20 DPS chip | no voxel destruction, interrupts heals/revives, 7 s cooldown |
| Healing | channel repairs Doom, Doom's Shield, or self | interrupted by any damage; max 15 Shield/s or 10 HP/s over 4 s; 16 s cooldown; max 2 bots healing Doom at once |
Rewards for Doombot play: see [[Economy-LiveOps]]. Doombot HUD = Doom's flight control + 3 ability buttons (Small Beam, X-ray, Healing).
