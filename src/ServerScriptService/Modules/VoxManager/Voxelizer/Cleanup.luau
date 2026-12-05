local Mesh = require(script.Parent.Mesh)
local Cleanup = {}

-- Drops crumbs below minVolume, then merges what is left.
function Cleanup.cleanupVoxels(voxels, minVolume: number)
	local kept = {}
	for _, v in voxels do
		if v.size.X * v.size.Y * v.size.Z >= minVolume then table.insert(kept, v) end
	end
	return Mesh.greedyMergeBlocks(kept)
end

-- Splits a block into a uniform voxel grid (used when finalVoxelSize > minSize).
function Cleanup.subdivideBlockToUniformVoxels(block, v: number)
	local out = {}
	local nx, ny, nz = math.floor(block.size.X / v), math.floor(block.size.Y / v), math.floor(block.size.Z / v)
	local corner = block.center - Vector3.new(nx, ny, nz) * v * 0.5
	for x = 0, nx - 1 do for y = 0, ny - 1 do for z = 0, nz - 1 do
		table.insert(out, { center = corner + Vector3.new(x + 0.5, y + 0.5, z + 0.5) * v, size = Vector3.one * v })
	end end end
	return out
end

return Cleanup
