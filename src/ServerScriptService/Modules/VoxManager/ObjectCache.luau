--!strict
-- Part pool from VoxManager (trimmed: only what the voxelizer uses). Free parts wait far away until taken.
local FAR = CFrame.new(2 ^ 24, 2 ^ 24, 2 ^ 24)

local Cache = {}
Cache.__index = Cache

function Cache:_expand(n: number)
	local added = {}
	for _ = 1, n do
		local p = self._Template:Clone() :: BasePart
		p.CFrame = FAR
		p.Parent = self.CacheHolder
		table.insert(self._Free, p)
	end
end

function Cache:GetPart(): BasePart
	if #self._Free == 0 then self:_expand(self._ExpandAmount) end
	return table.remove(self._Free) :: BasePart
end
function Cache:SetExpandAmount(n: number) self._ExpandAmount = n end
function Cache:Destroy() self.CacheHolder:Destroy() end

return {
	new = function(template: BasePart, size: number, container: Instance)
		local holder = Instance.new("Folder")
		holder.Name = "ObjectCache"
		local self = setmetatable({ CacheHolder = holder, _ExpandAmount = 50, _Template = template:Clone(), _Free = {} }, Cache)
		self:_expand(size)
		holder.Parent = container
		return self
	end,
}
