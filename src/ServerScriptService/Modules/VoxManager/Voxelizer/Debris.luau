local DebrisService = game:GetService("Debris")
local Debris = {}
-- Per hit: at most MAX_CHUNKS chunks, each SIZE_SCALE x its removed block (never above MAX_SIDE studs); IMPULSE = launch speed (studs/s) of a unit chunk at the blast centre.
local MAX_CHUNKS, MAX_SIDE, SIZE_SCALE, LIFE, IMPULSE = 16, 2, 0.45, 2.5, 34

-- Debris IS the removed volume: one chunk per removed octree block (scaled down, placed inside the block), so a small hit
-- throws a few small chunks and a big hit throws many bigger ones. `removed` = { {center, size} } in the target's local space.
function Debris.makeDebris(removed, cf: CFrame, hitPos: Vector3, radius: number, info, thin: Vector3)
	if #removed == 0 then return end
	local folder = workspace:FindFirstChild("VoxelDebris")
	if not folder then folder = Instance.new("Folder"); folder.Name = "VoxelDebris"; folder.Parent = workspace end
	for i = #removed, 2, -1 do local j = math.random(i); removed[i], removed[j] = removed[j], removed[i] end -- shuffle, then cap
	for i = 1, math.min(#removed, MAX_CHUNKS) do
		local b = removed[i]
		local size = Vector3.new(math.min(b.size.X * SIZE_SCALE, MAX_SIDE), math.min(b.size.Y * SIZE_SCALE, MAX_SIDE), math.min(b.size.Z * SIZE_SCALE, MAX_SIDE))
		local slack = (b.size - size) * 0.5
		local pos = cf * (b.center + Vector3.new((math.random() * 2 - 1) * slack.X, (math.random() * 2 - 1) * slack.Y, (math.random() * 2 - 1) * slack.Z))
		local p = Instance.new("Part")
		p.Size, p.Position = size, pos
		p.Material, p.Color, p.Transparency, p.Reflectance = info.Material, info.Color, info.Transparency, info.Reflectance
		p.CanQuery, p.CanTouch = false, false
		p.Parent = folder
		local away = pos - hitPos
		local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
		-- thin = world axis of the part's smallest side: pushing along it sends chunks out of the face instead of into the rest of the wall
		dir += thin * (if dir:Dot(thin) >= 0 then 1.5 else -1.5)
		-- Impulse (mass-scaled, so it works for any chunk size): strongest at the blast centre, fading to 40% at the edge; bigger chunks are heavier to move.
		local falloff = 1 - 0.6 * math.clamp(away.Magnitude / radius, 0, 1)
		local speed = IMPULSE * falloff * (0.7 + math.random() * 0.6) / math.max(1, size.Magnitude / 3)
		p:ApplyImpulse((dir.Unit + Vector3.new(0, 0.3, 0)).Unit * speed * p.AssemblyMass)
		p:ApplyAngularImpulse(Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6)) * p.AssemblyMass)
		DebrisService:AddItem(p, LIFE)
	end
end

return Debris
