--!strict
-- Per-map points placed in Studio: a random Part or Model carrying `tag` (its pivot + 3 studs up), else `fallback` (Config).
-- Tags: DoomSpawn, SurvivorSpawn, DoomHatches. Only Workspace counts (map templates in ServerStorage carry the tags too).
-- Read at each use (GetTagged is the engine's own index), so moving one in Studio just works.
local CollectionService = game:GetService("CollectionService")

return function(tag: string, fallback: Vector3): Vector3
	local pts = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsA("PVInstance") and p:IsDescendantOf(workspace) then table.insert(pts, p) end
	end
	local p = pts[math.random(1, math.max(1, #pts))]
	return if p then p:GetPivot().Position + Vector3.new(0, 3, 0) else fallback
end
