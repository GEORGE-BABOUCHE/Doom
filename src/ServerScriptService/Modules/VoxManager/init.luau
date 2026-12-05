--[[ VoxDestruct / VoxManager by @LxckyDev (octree sphere subtraction + greedy merge). Vendored from the user's Studio copy.
   Changes for this project are marked PROJECT: target folder, Core attribute, hit count, smaller cache, compact utils. ]]
local Voxelizer = require(script.Voxelizer)
local ObjectCache = require(script.ObjectCache)

local VoxManager = { VoxelCache = nil }

-- PROJECT: only parts inside `folder` can be carved; carved pieces are parented there too.
function VoxManager:setTarget(folder: Folder) Voxelizer.TargetFolder = folder end

function VoxManager:_createVoxelCache()
	local Template = Instance.new("Part")
	Template.Anchored = true
	local holder = Instance.new("Folder", workspace)
	holder.Name = "VoxelCache"
	self.VoxelCache = ObjectCache.new(Template, 400, holder) -- PROJECT: 400 not 10000
	self.VoxelCache:SetExpandAmount(100)
	Template:Destroy()
end

-- Subtracts a ball Part (unparented is fine) from every target part it touches. Returns how many parts were carved.
function VoxManager:voxelize(hitbox: Part, minSize: number, finalSize: number?, debris: boolean?): number
	if not self.VoxelCache then self:_createVoxelCache() end
	return Voxelizer.subtractHitbox(hitbox, minSize, finalSize, false, debris ~= false, self.VoxelCache)
end

return VoxManager
