# Step 3 — Voxel Destruction
Back to [[00-MASTER-PLAN]] · Prev: [[02-STEP-combat]] · Next: [[04-STEP-doombot-ai]]

**Status:** Complete (lean, partial). Design: server turns tagged `Destructible` Parts into real anchored voxel Parts (Roblox replicates them, so late joiners are correct and no Voxel.Delta/Snapshot/chunk renderer was needed); debris is client-only, pooled and capped (zero network). Verified in Studio: sphere damage + HP, 211 voxels drained in 3 frames under the 4ms budget, CoreDestroyed fires once, reset() restores all voxels, void kills a hero, debris spawns/caps at 150/expires, `tests/Voxel/VoxelGrid.spec.luau`. NOT built: structural-integrity collapse (item 7), rebuild (item 10), greedy meshing/chunk visuals, no Voxel net events. Placeholder castle is spawned by `TestCastle` (Config.Voxel.TestCastle).

## Goal
Server-authoritative destructible castle (walls, towers, gates, bridges, props) with void elimination and a basic rebuild mechanic.

## Task Breakdown
1. **Spike (1 day cap)** — prototype voxel representation options and measure: (a) real Parts per voxel, (b) logical grid server-side + pooled Parts/greedy-meshed chunks for visuals, (c) `WorldRoot:Raycast`-free grid math. Recommend **(b)**: logical grid on server, chunked visual instances. Record decision here. Resolves GDD open question on resolution (config, start 4 studs).
2. **VoxelGrid** — sparse grid per destructible: `cells[x,y,z] = {hp, material}`; world↔grid conversion; neighbors; HP per material (wall = 100).
3. **Authoring pipeline** — tag castle models via CollectionService (`Destructible`) with attributes (`VoxelSize`, `Material`, `HpOverride`); `VoxelService` voxelizes tagged models at round start.
4. **Damage API** — `VoxelService.damageSphere(pos, radius, dmg, source)` and `damageRay(...)`; falloff by distance; called by CombatService explosives & Doom abilities. No client entry point.
5. **DestructionQueue** — batch removals per frame with a time budget (config ms); spreads big explosions across frames using `dt` and a budget, not a fixed count.
6. **Replication** — server→client `Voxel.Delta` batches (chunk id + removed cell list, compact); late-joiners get a full snapshot. Client `VoxelRenderer` applies deltas, spawns debris cosmetically (client-only, capped).
7. **Structural integrity (basic)** — flood-fill from anchored cells (ground/keep); disconnected islands collapse after a short delay. Gate behind config; cap work per frame.
8. **VoidDetector** — floor voxel destruction triggers check of players/bots over the hole; Heroes falling below `VoidY` or flagged over void are eliminated via `CombatService` (cause = "Void"). Void perimeter kill-plane too.
9. **Core objective** — castle core (inner keep) with its own HP; `CoreDestroyed` signal for Round win condition (Step 5). Keep voxels have higher HP multiplier.
10. **Rebuild (proposal, flagged)** — Heroes spend a resource to restore a destroyed chunk: server validates range, cost, cooldown, round phase. Config-driven; default off until playtested.
11. **Reset** — `VoxelService.reset()` restores castle for next round without leaking Instances.
12. **Tests** — grid math, sphere damage, flood-fill, queue budget.

## Files / Modules
```
Services/VoxelService/{init,VoxelGrid,Voxelizer,DestructionQueue,StructuralCheck,VoidDetector,Rebuild}.luau
Modules/Shared/Config/Voxel.luau                (extend)
Modules/Client/VoxelRenderer/{init,ChunkMesh,Debris}.luau
NetWorking/NetWorkEvents.luau                   (Voxel.Delta, Voxel.Snapshot, Voxel.RebuildRequest)
tests/Voxel/*.spec.luau
```

## Architecture Notes
- **Server-authoritative:** only server code (CombatService/DoomService) can call damage APIs. Only client→server voxel event is `RebuildRequest`, fully validated (role=Hero, range, cost, cooldown, phase, target is rebuildable).
- **QuickNet:** `Voxel.Delta` server→client, batched once per Heartbeat max; serialize with QuickNet datatypes (cell coords as packed ints).
- **dt:** destruction queue consumes a ms budget per frame; structural collapse delays and debris lifetimes accumulate `dt`.
- **Anti-cheat:** rebuild rate limit; ignore any client hint of what was hit; server decides which cells break.
- **Perf:** chunk visuals (e.g. 8³ cells); never one Part per cell for large walls; pool Parts; cap debris per client.

## Acceptance Criteria
- [ ] Spike decision documented; resolution configurable without code change.
- [ ] 100-HP wall voxels break under sustained damage; explosion removes expected sphere of voxels.
- [ ] Server avg cost for destruction work ≤ configured budget (e.g. 4ms/frame) during a 50-voxel-per-frame stress test.
- [ ] Late-joining client sees the current destroyed state.
- [ ] Player standing over a destroyed floor section is eliminated; void perimeter kills instantly.
- [ ] Disconnected wall chunks collapse (when enabled) without frame spikes.
- [ ] `CoreDestroyed` fires once; `reset()` fully restores castle with no leaked Instances.
- [ ] No client call can cause destruction.
