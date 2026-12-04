--!strict
-- Placeholder arena (Config.Voxel.TestCastle), all cubes: ring wall, pillars, statues, barricades, a tower.
-- The baseplate is the indestructible bedrock. Replace with the real map by tagging Parts "Destructible".
local CollectionService = game:GetService("CollectionService")

local function box(center: Vector3, size: Vector3, color: Color3?)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.Material = true, size, Enum.Material.Brick
	p.CFrame = CFrame.new(center.X, size.Y / 2, center.Z) -- centre given on the ground plane, y derived from height
	p.Color = color or Color3.fromRGB(150, 140, 130)
	CollectionService:AddTag(p, "Destructible")
	p.Parent = workspace
end

return function()
	local c = Vector3.new(0, 0, -80)
	local half, h, t = 60, 16, 4
	box(c + Vector3.new(0, 0, half), Vector3.new(half * 2 + t, h, t)) -- front wall
	box(c + Vector3.new(0, 0, -half), Vector3.new(half * 2 + t, h, t)) -- back wall
	box(c + Vector3.new(-half, 0, 0), Vector3.new(t, h, half * 2 - t)) -- side walls
	box(c + Vector3.new(half, 0, 0), Vector3.new(t, h, half * 2 - t))
	for _, p in { { -30, -30 }, { 30, -30 }, { -30, 30 }, { 30, 30 }, { 12, -40 }, { -12, 40 }, { -40, 12 }, { 40, -12 } } do
		box(c + Vector3.new(p[1], 0, p[2]), Vector3.new(6, 20, 6), Color3.fromRGB(170, 165, 160)) -- pillars
	end
	for _, p in { { -14, -14 }, { 14, -14 }, { -14, 14 }, { 14, 14 } } do
		box(c + Vector3.new(p[1], 0, p[2]), Vector3.new(4, 8, 4), Color3.fromRGB(200, 190, 150)) -- statues
	end
	for _, p in { { -20, 0 }, { 20, 0 }, { 0, -20 }, { 0, 20 }, { -8, 8 }, { 8, -8 } } do
		box(c + Vector3.new(p[1], 0, p[2]), Vector3.new(12, 6, 3), Color3.fromRGB(120, 110, 100)) -- barricades / cover
	end
	box(c + Vector3.new(-44, 0, -44), Vector3.new(16, 40, 16), Color3.fromRGB(140, 130, 125)) -- tower
end
