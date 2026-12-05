--!nonstrict
-- EasyCast: one place for every hit check, with built-in debug drawing.
--   rayCast      thin things (chains, rifle)              sphereCast / blockCast   swept volumes (laser beam)
--   overlapBox   melee hitboxes (oriented, catches parts already inside)   overlapSphere   explosions / smash radius
-- Debug: set workspace attribute "DebugHits" = true (AdminPanel button / `hitboxes` admin command). Hits draw green, misses red.
-- Server draws replicate to everyone; client draws are local.
local Debris = game:GetService("Debris")

local CONFIG = {
	rayColor = Color3.fromRGB(255, 60, 60), hitColor = Color3.fromRGB(60, 255, 90),
	rayWidth = 0.12, shapeTransparency = 0.7, LifeTime = 0.6,
}

local EasyCast = {}
export type Optionals = { params: RaycastParams?, overlap: OverlapParams?, debug: boolean?, life: number? }

local function folder(name: string): Folder
	local main = workspace:FindFirstChild("EasyCast")
	if not main then main = Instance.new("Folder"); main.Name = "EasyCast"; main.Parent = workspace end
	local f = main:FindFirstChild(name)
	if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = main end
	return f
end

local function enabled(o: Optionals?): boolean
	return (o and o.debug) or workspace:GetAttribute("DebugHits") == true
end

local function ghost(part: Part, color: Color3, o: Optionals?, parent: Folder)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color = Enum.Material.Neon, color
	part.Parent = parent
	Debris:AddItem(part, (o and o.life) or CONFIG.LifeTime)
end

local function drawLine(a: Vector3, b: Vector3, hit: boolean, o: Optionals?)
	local len = (b - a).Magnitude
	if len < 1e-3 then return end
	local p = Instance.new("Part")
	p.Size = Vector3.new(CONFIG.rayWidth, CONFIG.rayWidth, len)
	p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2)
	p.Transparency = 0.2
	ghost(p, if hit then CONFIG.hitColor else CONFIG.rayColor, o, folder("Rays"))
end

local function drawBox(cf: CFrame, size: Vector3, hit: boolean, o: Optionals?)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Transparency = size, cf, CONFIG.shapeTransparency
	ghost(p, if hit then CONFIG.hitColor else CONFIG.rayColor, o, folder("Shapes"))
end

local function drawSphere(pos: Vector3, radius: number, hit: boolean, o: Optionals?)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Position, p.Transparency = Enum.PartType.Ball, Vector3.one * radius * 2, pos, CONFIG.shapeTransparency
	ghost(p, if hit then CONFIG.hitColor else CONFIG.rayColor, o, folder("Shapes"))
end

-- ---- sweeps ------------------------------------------------------------------------------------------------------

function EasyCast:rayCast(origin: Vector3, direction: Vector3, o: Optionals?): RaycastResult?
	local r = workspace:Raycast(origin, direction, o and o.params)
	if enabled(o) then drawLine(origin, if r then r.Position else origin + direction, r ~= nil, o) end
	return r
end

function EasyCast:sphereCast(origin: Vector3, radius: number, direction: Vector3, o: Optionals?): RaycastResult?
	local r = workspace:Spherecast(origin, radius, direction, o and o.params)
	if enabled(o) then
		local travel = if r then direction.Unit * r.Distance else direction
		drawLine(origin, origin + travel, r ~= nil, o)
		drawSphere(origin + travel, radius, r ~= nil, o)
	end
	return r
end

function EasyCast:blockCast(cf: CFrame, size: Vector3, direction: Vector3, o: Optionals?): RaycastResult?
	local r = workspace:Blockcast(cf, size, direction, o and o.params)
	if enabled(o) then
		local travel = if r then direction.Unit * r.Distance else direction
		drawBox(cf + travel, size, r ~= nil, o)
	end
	return r
end

-- ---- overlaps (bounding boxes / volumes) --------------------------------------------------------------------------

-- Oriented box: finds every part touching the box, including ones already inside it (sweeps cannot do that).
function EasyCast:overlapBox(cf: CFrame, size: Vector3, o: Optionals?): { BasePart }
	local parts = workspace:GetPartBoundsInBox(cf, size, o and o.overlap)
	if enabled(o) then drawBox(cf, size, #parts > 0, o) end
	return parts
end

function EasyCast:overlapSphere(pos: Vector3, radius: number, o: Optionals?): { BasePart }
	local parts = workspace:GetPartBoundsInRadius(pos, radius, o and o.overlap)
	if enabled(o) then drawSphere(pos, radius, #parts > 0, o) end
	return parts
end

-- Debug-only marker for effects that do their own math (grenade radius).
function EasyCast:showSphere(pos: Vector3, radius: number, o: Optionals?)
	if enabled(o) then drawSphere(pos, radius, true, o) end
end

-- Unique models owning the given parts (a character is hit once however many limbs overlap).
function EasyCast.modelsOf(parts: { BasePart }, accept: ((Model) -> boolean)?): { Model }
	local seen, out = {}, {}
	for _, p in parts do
		local m = p:FindFirstAncestorOfClass("Model")
		while m and m.Parent and m.Parent:IsA("Model") do m = m.Parent end -- outermost model (accessory models etc.)
		if m and not seen[m] and (not accept or accept(m)) then seen[m] = true; table.insert(out, m) end
	end
	return out
end

function EasyCast.overlapParams(include: { Instance }?, exclude: { Instance }?): OverlapParams
	local p = OverlapParams.new()
	if include then p.FilterType, p.FilterDescendantsInstances = Enum.RaycastFilterType.Include, include
	elseif exclude then p.FilterType, p.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, exclude end
	return p
end

return EasyCast
