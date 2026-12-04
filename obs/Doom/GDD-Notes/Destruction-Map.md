# Destruction, Map, Ragdoll (GDD 9, 11, 12)
## Voxel tech (GDD 9)
- Triggered by Doom: Overdrive, Flight, Laser, Energy Blast, some finishers. Removes walls/supports, exposes hiders, opens paths, removes cover.
- Dynamic **octree** subdivision of struck geometry down to **4x4x4 studs** min. **Greedy meshing** after impacts merges intact neighbours. **Pool/reuse Parts**, work spread across frames. Server does structural cutouts (accurate hitboxes); **client renders rubble: 60-80 active chunks, fade after 4-5 s**. Must run well on PC AND mobile.
## Doom's Castle (GDD 11), first map
- 450 x 450 stud playable area, towers 120-160 studs high, invisible flight ceiling ~220 studs.
- Zones: Central Courtyard (statues, fountains, barricades), Great Hall + Throne Room (Doom spawn, pillars, balconies), Ramparts + 3-4 Watchtowers (high ground, web anchors), Catacomb Tunnels (cover, revive routes, flanks).
- Spawns: Doom on Great Hall steps/balcony; Survivors at outer Gatehouse + stone bridge; Doombots at four concealed hatches.
- **Destructible:** castle walls, watchtower upper walls, pillars, throne-room ceiling panels, bridges, balustrades, statues, courtyard cover, outer perimeter walls/cliff-edge barriers (cliff = kill zone). **Indestructible:** bedrock floor, slim iron tower frames (swing points stay).
- **Void kill zone:** below a Y 20 studs under the lowest walkable floor -> instant elimination and starts Doombot conversion countdown.
- Second map (destructible city block) is future.
## Ragdoll / launch (GDD 12)
| Source | Ragdoll | Knockback | Map-launch risk |
|---|---|---|---|
| Doom 3rd punch | 1.5 s | 15-25 studs | low |
| Energy Blast direct | 2.0 s | 30-45 | medium |
| Laser sustained | 1.0 s | 10-15 | low |
| Hulk Gamma Leap landing | 2.0 s | 30-45 | medium |
| Thor Bifrost Slam | 2.5 s | 50-70 | high |
| Doom Overload punch | 2.5 s | 50-70 | high |
Web Swing / Iron Man Dash recover from launches; Vibranium Block reduces knockback.
