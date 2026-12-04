# Voxels ([[03-STEP-voxel-destruction]], still the MVP version)
- Tag a Part `Destructible` (attrs `VoxelSize`, `HpOverride`). `VoxelService.Start` replaces it with anchored 4-stud voxel Parts in `workspace.Voxels` (pristine clone kept for `reset()`).
- API: `damageSphere(pos, radius, dmg, source)` returns how many voxels it newly queued (Doom uses that for Overload +1 per cluster), `.reset()`. `CombatService.applyRadial` also calls it. Removal is budgeted (`Config.Voxel.BudgetMs`). Heroes/Survivors below `Config.Voxel.VoidY` are killed ("Void").
- Client `VoxelRenderer`: debris from voxels leaving the folder: 70 chunks max, 4.5 s life (GDD 60-80 / 4-5 s), pooled, local only. Debug **G** blast in Studio (`Debug.Blast`).
- Doom smashes voxels while in Overdrive/Flight (server `damageSphere` ahead of him); his client turns CanCollide off on nearby voxels so he does not stop on walls the server has not removed yet.
- `Config.Voxel.TestCastle = true` spawns the cube arena (`TestCastle.luau`: ring wall, pillars, statues, cover, tower; ~850 voxels). Baseplate = indestructible bedrock.
- Still missing vs GDD: octree subdivision, greedy meshing, part pooling, fixed-step physics, mobile benchmark, real map, structural collapse, rebuild.
