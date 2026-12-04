--!strict
-- Pure math (no Roblox deps) so it can be tested with the luau CLI.
local VoxelGrid = {}

export type Cell = { x: number, y: number, z: number, sx: number, sy: number, sz: number } -- centre offset + size

local function axis(len: number, v: number): { { number } }
	local n = math.max(1, math.ceil(len / v - 1e-6))
	local out = {}
	for i = 0, n - 1 do
		local s = math.min(v, len - i * v)
		table.insert(out, { -len / 2 + i * v + s / 2, s })
	end
	return out
end

-- Splits a box into voxel-sized cells (edge cells shrink to fit), offsets relative to the box centre.
function VoxelGrid.cells(sx: number, sy: number, sz: number, v: number): { Cell }
	local out: { Cell } = {}
	for _, a in axis(sx, v) do
		for _, b in axis(sy, v) do
			for _, c in axis(sz, v) do
				table.insert(out, { x = a[1], y = b[1], z = c[1], sx = a[2], sy = b[2], sz = c[2] })
			end
		end
	end
	return out
end

function VoxelGrid.falloff(dist: number, radius: number, dmg: number): number
	if dist >= radius then return 0 end
	return dmg * (1 - dist / radius)
end

return VoxelGrid
