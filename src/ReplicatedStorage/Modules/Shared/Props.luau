--!strict
-- The Blender-modelled props (art/tools/props_build.py -> PropData, generated) rebuilt from plain parts, so nothing has to
-- be uploaded: Block / Cylinder / Wedge parts, SpecialMesh spheres for rounded bits. Cosmetic only: Massless, no collision /
-- query / touch, welded to a body part, SmoothPlastic (Neon for glows). Used by Costumes (server) and CharacterAnim (rifle).
local PropData = require(script.Parent.PropData) :: { [string]: { { any } } }

local Props = {}

-- Welds prop `name` to `limb`. `offset` = where the prop's attach point sits in limb space (unscaled studs); parts are
-- parented to `parent` and named `prefix .. partName` (CharacterAnim hides "Shield..." / "Hammer..." while thrown).
-- Returns the parts by their Blender name (e.g. "Muzzle").
function Props.attach(name: string, limb: BasePart, offset: CFrame, scale: number, parent: Instance, prefix: string?): { [string]: BasePart }
	local rows = PropData[name]
	local made: { [string]: BasePart } = {}
	if not rows then return made end
	local base = CFrame.new(offset.Position * scale) * offset.Rotation
	for _, r in rows do
		local p: BasePart = if r[1] == "Wedge" then Instance.new("WedgePart") else Instance.new("Part")
		if r[1] == "Cylinder" then (p :: Part).Shape = Enum.PartType.Cylinder end
		p.Size = Vector3.new(r[2], r[3], r[4]) * scale
		local cf = base * CFrame.new(r[5] * scale, r[6] * scale, r[7] * scale, r[8], r[9], r[10], r[11], r[12], r[13], r[14], r[15], r[16])
		p.Color = Color3.fromRGB(r[17], r[18], r[19])
		p.Material = if r[20] then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, not r[20]
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if r[21] then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		p.Name = (prefix or name) .. r[22]
		p.CFrame = limb.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = limb, p, cf, p
		p.Parent = parent
		made[r[22]] = p
	end
	return made
end

return Props
