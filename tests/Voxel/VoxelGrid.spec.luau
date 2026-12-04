-- run: luau tests/Voxel/VoxelGrid.spec.luau
local G = require("../../src/ServerScriptService/Services/VoxelService/VoxelGrid")
local function vol(cells) local t = 0 for _, c in cells do t += c.sx * c.sy * c.sz end return t end
local c = G.cells(10, 6, 4, 4) -- 3 x 2 x 1
assert(#c == 6 and math.abs(vol(c) - 240) < 1e-6, "cells tile the box exactly")
assert(#G.cells(4, 4, 4, 4) == 1 and #G.cells(1, 1, 1, 4) == 1, "small boxes -> one cell")
local lo, hi = math.huge, -math.huge
for _, x in G.cells(10, 4, 4, 4) do lo = math.min(lo, x.x - x.sx / 2); hi = math.max(hi, x.x + x.sx / 2) end
assert(math.abs(lo + 5) < 1e-6 and math.abs(hi - 5) < 1e-6, "cells stay inside box bounds")
assert(G.falloff(0, 10, 100) == 100 and G.falloff(5, 10, 100) == 50 and G.falloff(10, 10, 100) == 0 and G.falloff(99, 10, 100) == 0)
print("VoxelGrid OK")
