-- Octree sphere subtraction + greedy merge (VoxDestruct by @LxckyDev), PROJECT changes marked.
local Utils = require(script.Utils)
local Mesh = require(script.Mesh)
local Cleanup = require(script.Cleanup)
local Debris = require(script.Debris)

local VoxDestruct = { VoxelCache = nil, TargetFolder = nil :: Folder? }

-- Octree: whole box inside the sphere -> gone, outside -> kept whole, straddling -> split in 8 until minSize.
-- PROJECT: `removed` collects every block taken out of the part (used as debris).
local function subdivide(center: Vector3, half: Vector3, sphereCenter: Vector3, radius: number, minSize: number, removed: { any })
	if Utils.isAABBInsideSphere(center, half, sphereCenter, radius) then table.insert(removed, { center = center, size = half * 2 }); return {} end
	local full = half * 2
	if Utils.isAABBOutsideSphere(center, half, sphereCenter, radius) then return { { center = center, size = full } } end
	if full.X <= minSize and full.Y <= minSize and full.Z <= minSize then
		if (center - sphereCenter).Magnitude >= radius then return { { center = center, size = full } } end
		table.insert(removed, { center = center, size = full })
		return {}
	end
	-- PROJECT: split only the axes still longer than minSize (the original halved all three, leaving paper-thin slivers on thin walls)
	local sx, sy, sz = full.X > minSize, full.Y > minSize, full.Z > minSize
	local h = Vector3.new(if sx then half.X * 0.5 else half.X, if sy then half.Y * 0.5 else half.Y, if sz then half.Z * 0.5 else half.Z)
	local blocks = {}
	for x = if sx then -1 else 0, if sx then 1 else 0, 2 do for y = if sy then -1 else 0, if sy then 1 else 0, 2 do for z = if sz then -1 else 0, if sz then 1 else 0, 2 do
		for _, b in subdivide(center + Vector3.new(h.X * x, h.Y * y, h.Z * z), h, sphereCenter, radius, minSize, removed) do table.insert(blocks, b) end
	end end end
	return blocks
end

local function carve(target: Part, hitbox: Part, minSize: number, finalSize: number?, randomColor: boolean, debris: boolean)
	local cf, folder = target.CFrame, VoxDestruct.TargetFolder :: Folder
	local radius = hitbox.Size.X / 2
	local removed = {}
	local blocks = Mesh.greedyMergeBlocks(subdivide(Vector3.zero, target.Size * 0.5, cf:PointToObjectSpace(hitbox.Position), radius, minSize, removed))
	local info = { Color = target.Color, Material = target.Material, Transparency = target.Transparency, Reflectance = target.Reflectance, CanCollide = target.CanCollide }
	local core, hpOverride, walkable = target:GetAttribute("Core"), target:GetAttribute("HpOverride"), target:GetAttribute("Walkable")
	target:Destroy()
	if debris then local ts = target.Size
		local thin = if ts.X <= ts.Y and ts.X <= ts.Z then cf.RightVector elseif ts.Y <= ts.Z then cf.UpVector else cf.LookVector
		Debris.makeDebris(removed, cf, hitbox.Position, radius, info, thin) end
	local final = {}
	if finalSize and finalSize > minSize then
		for _, b in blocks do for _, v in Cleanup.subdivideBlockToUniformVoxels(b, finalSize) do table.insert(final, v) end end
	else
		final = blocks
	end
	for _, v in Cleanup.cleanupVoxels(final, 0.5) do
		local part = VoxDestruct.VoxelCache:GetPart()
		part.Size, part.CFrame, part.Anchored = v.size, cf * CFrame.new(v.center), true
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Transparency, part.Reflectance, part.Material, part.Color = info.Transparency, info.Reflectance, info.Material, info.Color
		part.CanCollide = info.CanCollide -- PROJECT: decor (windows, banners, paving pattern) stays non-colliding
		if randomColor then part.BrickColor = BrickColor.Random() end
		part.Name = "MeshedVoxel"
		part:SetAttribute("Destroyable", true)
		part:SetAttribute("Core", core) -- PROJECT: pieces keep the castle-core marker
		part:SetAttribute("HpOverride", hpOverride)
		part:SetAttribute("Walkable", walkable) -- PROJECT: stair/ramp pieces stay walkable (Doom's client never softens them)
		part.Parent = folder -- PROJECT: our folder, not workspace.CurrentVoxels
	end
end

-- Returns how many target parts were carved.
function VoxDestruct.subtractHitbox(hitbox: Part, minSize: number, finalSize: number?, randomColor: boolean, debris: boolean, cache): number
	VoxDestruct.VoxelCache = cache
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include -- PROJECT: only our destructible folder (never the baseplate/characters)
	params.FilterDescendantsInstances = { VoxDestruct.TargetFolder :: Folder }
	local n = 0
	for _, object in workspace:GetPartBoundsInRadius(hitbox.Position, hitbox.Size.X / 2, params) do
		if object:IsA("Part") and object.Shape == Enum.PartType.Block then -- PROJECT: other shapes break whole (VoxelService)
			carve(object, hitbox, minSize, finalSize, randomColor, debris)
			n += 1
		end
	end
	return n
end

return VoxDestruct
