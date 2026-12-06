--!strict
-- Cartoon costumes (art direction: SmoothPlastic + flat colours, Neon only for glows): body colours + props welded to the R6
-- limbs for Doom, every hero, Doombots and AI soldiers. Props are cosmetic only: Massless, no collision / query / touch, so
-- hitboxes, raycasts and physics are unchanged; they ride along with ragdolls (welds, not Motor6Ds).
-- The player's own clothes / accessories / face are stashed and come back with Costumes.clear (unpicking a hero in Prep).
-- Thrown props are named "Shield..." / "Hammer..." so clients hide them while ShieldAway / HammerAway (CharacterAnim).
local Props = require(game:GetService("ReplicatedStorage").Modules.Shared.Props)
local Costumes = {}

local C = Color3.fromRGB
type Prop = { limb: string, size: Vector3, at: Vector3, rot: Vector3?, color: Color3, neon: boolean?, shape: Enum.PartType?, name: string? }
type Model = { name: string, limb: string, at: Vector3, rot: Vector3?, prefix: string? } -- a Blender prop (Shared/Props)
type Kit = { head: Color3?, torso: Color3, arms: Color3, legs: Color3, mask: boolean?, props: { Prop }, models: { Model }? }

local function v(x: number, y: number, z: number): Vector3 return Vector3.new(x, y, z) end
local function band(limb: string, y: number, h: number, color: Color3, grow: number?): Prop
	local g = grow or 0.06
	local w = if limb == "Torso" then 2 else 1
	return { limb = limb, size = v(w + g, h, 1 + g), at = v(0, y, 0), color = color }
end
local function cape(color: Color3): Prop return { limb = "Torso", size = v(2.2, 3.4, 0.18), at = v(0, -0.6, 0.64), rot = v(-8, 0, 0), color = color } end
local function join(...: { Prop }): { Prop }
	local out = {}
	for _, list in { ... } do for _, p in list do table.insert(out, p) end end
	return out
end

local STEEL, DARK, GOLD, WHITE = C(150, 156, 170), C(52, 56, 68), C(232, 184, 64), C(240, 240, 245)
local KITS: { [string]: Kit } = {
	Doom = { head = C(170, 176, 190), torso = C(40, 120, 72), arms = C(100, 106, 122), legs = C(64, 68, 82), mask = true, props = join({
		cape(C(30, 100, 62)),
		{ limb = "Torso", size = v(2.3, 0.45, 1.35), at = v(0, 1.05, 0.1), color = C(36, 112, 70) }, -- collar
		{ limb = "Head", size = v(1.45, 1.35, 0.5), at = v(0, 0.05, 0.45), color = C(36, 112, 70) }, -- hood back
		{ limb = "Head", size = v(1.45, 0.3, 1.3), at = v(0, 0.72, 0.05), color = C(36, 112, 70) }, -- hood top
		band("Torso", -0.82, 0.28, GOLD),
		band("Left Arm", -0.55, 0.9, STEEL), band("Right Arm", -0.55, 0.9, STEEL), -- gauntlets
		band("Left Arm", 0.85, 0.35, STEEL, 0.16), band("Right Arm", 0.85, 0.35, STEEL, 0.16), -- shoulder plates
		band("Left Leg", -0.65, 0.7, DARK), band("Right Leg", -0.65, 0.7, DARK), -- boots
	}), models = { { name = "DoomMask", limb = "Head", at = v(0, 0, 0) } } },
	Captain = { head = C(40, 72, 172), torso = C(40, 72, 172), arms = C(40, 72, 172), legs = C(40, 72, 172), props = {
		band("Torso", -0.25, 0.2, C(205, 40, 50), 0.04), band("Torso", -0.45, 0.2, WHITE, 0.04), band("Torso", -0.65, 0.2, C(205, 40, 50), 0.04),
		{ limb = "Torso", size = v(0.45, 0.45, 0.06), at = v(0, 0.35, -0.52), rot = v(0, 0, 45), color = WHITE }, -- chest star
		{ limb = "Head", size = v(0.22, 0.3, 0.06), at = v(0, 0.42, -0.63), color = WHITE }, -- helmet "A"
		band("Left Arm", -0.7, 0.6, C(205, 40, 50)), band("Right Arm", -0.7, 0.6, C(205, 40, 50)), -- gloves
		band("Left Leg", -0.6, 0.8, C(205, 40, 50)), band("Right Leg", -0.6, 0.8, C(205, 40, 50)), -- boots
	}, models = { { name = "Shield", limb = "Left Arm", at = v(-0.62, -0.3, 0), rot = v(0, 90, 0), prefix = "Shield" } } },
	Spider = { head = C(205, 32, 42), torso = C(205, 32, 42), arms = C(205, 32, 42), legs = C(40, 72, 172), mask = true, props = join({
		{ limb = "Torso", size = v(0.32, 2.03, 1.03), at = v(0.86, 0, 0), color = C(40, 72, 172) }, -- side panels
		{ limb = "Torso", size = v(0.32, 2.03, 1.03), at = v(-0.86, 0, 0), color = C(40, 72, 172) },
		{ limb = "Torso", size = v(0.18, 0.55, 0.06), at = v(0, 0.3, -0.52), color = C(25, 25, 30) }, -- emblem
		{ limb = "Torso", size = v(0.6, 0.1, 0.06), at = v(0, 0.35, -0.52), rot = v(0, 0, 30), color = C(25, 25, 30) },
		{ limb = "Torso", size = v(0.6, 0.1, 0.06), at = v(0, 0.35, -0.52), rot = v(0, 0, -30), color = C(25, 25, 30) },
		band("Left Leg", -0.7, 0.6, C(205, 32, 42)), band("Right Leg", -0.7, 0.6, C(205, 32, 42)), -- boots
	}), models = { { name = "SpiderEyes", limb = "Head", at = v(0, 0, 0) } } },
	Hulk = { head = C(100, 176, 72), torso = C(100, 176, 72), arms = C(100, 176, 72), legs = C(112, 62, 142), props = {
		{ limb = "Torso", size = v(2.5, 2.2, 1.35), at = v(0, 0.05, 0), color = C(100, 176, 72) }, -- bulk (visual only)
		band("Left Arm", 0.4, 1.2, C(100, 176, 72), 0.35), band("Right Arm", 0.4, 1.2, C(100, 176, 72), 0.35),
		band("Left Arm", -0.68, 0.7, C(92, 166, 66), 0.28), band("Right Arm", -0.68, 0.7, C(92, 166, 66), 0.28), -- fists
		{ limb = "Head", size = v(1.16, 0.42, 1.16), at = v(0, 0.46, 0.04), color = C(30, 30, 36) }, -- hair
		band("Torso", -0.88, 0.26, C(80, 44, 104), 0.5),
		band("Left Leg", 0.3, 1.3, C(112, 62, 142), 0.18), band("Right Leg", 0.3, 1.3, C(112, 62, 142), 0.18), -- torn pants
	} },
	Thor = { head = C(236, 196, 160), torso = C(58, 62, 78), arms = C(236, 196, 160), legs = C(46, 46, 56), props = {
		cape(C(192, 36, 42)),
		{ limb = "Torso", size = v(0.32, 0.32, 0.06), at = v(0.45, 0.45, -0.52), color = STEEL }, -- armour discs
		{ limb = "Torso", size = v(0.32, 0.32, 0.06), at = v(-0.45, 0.45, -0.52), color = STEEL },
		{ limb = "Torso", size = v(0.32, 0.32, 0.06), at = v(0.45, -0.1, -0.52), color = STEEL },
		{ limb = "Torso", size = v(0.32, 0.32, 0.06), at = v(-0.45, -0.1, -0.52), color = STEEL },
		{ limb = "Head", size = v(1.18, 0.42, 1.18), at = v(0, 0.46, 0.08), color = C(240, 200, 90) }, -- hair
		{ limb = "Head", size = v(1.18, 1.0, 0.3), at = v(0, 0.05, 0.52), color = C(240, 200, 90) },
		band("Left Arm", -0.6, 0.5, STEEL), band("Right Arm", -0.6, 0.5, STEEL), -- bracers
		band("Left Leg", -0.6, 0.8, C(36, 36, 44)), band("Right Leg", -0.6, 0.8, C(36, 36, 44)),
	}, models = { { name = "Hammer", limb = "Right Arm", at = v(0, -1.35, 0), rot = v(180, 0, 0), prefix = "Hammer" } } },
	Iron = { head = C(228, 178, 62), torso = C(178, 32, 38), arms = C(178, 32, 38), legs = C(178, 32, 38), mask = true, props = join({
		{ limb = "Torso", size = v(0.46, 0.46, 0.08), at = v(0, 0.35, -0.53), rot = v(0, 0, 45), color = C(150, 240, 255), neon = true }, -- arc reactor
		band("Left Arm", -0.6, 0.7, GOLD), band("Right Arm", -0.6, 0.7, GOLD),
		band("Left Leg", 0, 0.45, GOLD), band("Right Leg", 0, 0.45, GOLD),
	}), models = { { name = "IronHelmet", limb = "Head", at = v(0, 0, 0) } } },
	Doombot = { head = C(112, 118, 134), torso = C(132, 138, 154), arms = C(118, 124, 140), legs = C(98, 104, 120), mask = true, props = {
		{ limb = "Head", size = v(0.12, 0.6, 0.12), at = v(0.38, 0.9, 0), color = DARK }, -- antenna
		{ limb = "Head", size = v(0.26, 0.26, 0.26), at = v(0.38, 1.25, 0), color = C(90, 255, 130), neon = true, shape = Enum.PartType.Ball },
		{ limb = "Torso", size = v(1.6, 1.0, 0.1), at = v(0, 0.25, -0.53), color = DARK }, -- chest plate + core
		{ limb = "Torso", size = v(0.36, 0.36, 0.06), at = v(0, 0.25, -0.6), color = C(90, 255, 130), neon = true },
		band("Left Arm", 0.8, 0.4, DARK, 0.14), band("Right Arm", 0.8, 0.4, DARK, 0.14),
		band("Left Leg", -0.7, 0.6, DARK), band("Right Leg", -0.7, 0.6, DARK),
	}, models = { { name = "DoomMask", limb = "Head", at = v(0, 0, 0) } } },
	Soldier = { head = C(234, 190, 150), torso = C(84, 102, 70), arms = C(84, 102, 70), legs = C(70, 76, 62), props = { -- AI soldiers (players keep their avatar)
		{ limb = "Head", size = v(1.34, 0.5, 1.34), at = v(0, 0.5, 0.02), color = C(74, 90, 62) }, -- helmet
		{ limb = "Torso", size = v(2.12, 1.4, 1.2), at = v(0, 0.2, 0), color = C(60, 70, 56) }, -- vest
		band("Torso", -0.85, 0.25, C(48, 44, 40)),
		band("Left Leg", -0.7, 0.6, C(40, 38, 36)), band("Right Leg", -0.7, 0.6, C(40, 38, 36)),
	} },
}
-- a converted hero keeps a visual trait (GDD 10): a chest band in the hero's main colour
local TRAIT: { [string]: Color3 } = { Captain = C(40, 72, 172), Spider = C(205, 32, 42), Hulk = C(100, 176, 72), Thor = C(192, 36, 42), Iron = C(178, 32, 38) }

type Stash = { items: { Instance }, colors: { [BasePart]: Color3 } }
local stash: { [Model]: Stash } = setmetatable({}, { __mode = "k" }) :: any

local LIMBS = { Head = "head", Torso = "torso", ["Left Arm"] = "arms", ["Right Arm"] = "arms", ["Left Leg"] = "legs", ["Right Leg"] = "legs" }

-- Removes the costume and gives the player's own look back.
function Costumes.clear(ch: Model)
	local old = ch:FindFirstChild("Costume")
	if old then old:Destroy() end
	local s = stash[ch]
	if not s then return end
	stash[ch] = nil
	for part, color in s.colors do if part.Parent then part.Color = color end end
	for _, item in s.items do pcall(function() item.Parent = if item:IsA("Decal") then ch:FindFirstChild("Head") else ch end) end
end

-- kind = "Doom" | hero id | "Doombot" | "Soldier"; trait = hero id a Doombot keeps a colour band of.
function Costumes.apply(ch: Model, kind: string, trait: string?)
	local kit = KITS[kind]
	if not kit then return end
	Costumes.clear(ch)
	local s: Stash = { items = {}, colors = {} }
	stash[ch] = s
	for _, d in ch:GetChildren() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Accessory") or d:IsA("CharacterMesh") or d:IsA("BodyColors") then
			table.insert(s.items, d)
			d.Parent = nil
		end
	end
	local head = ch:FindFirstChild("Head")
	local face = head and head:FindFirstChildOfClass("Decal")
	if face and kit.mask then table.insert(s.items, face); face.Parent = nil end
	for limb, key in LIMBS do
		local p = ch:FindFirstChild(limb)
		local color = (kit :: any)[key]
		if p and p:IsA("BasePart") and color then s.colors[p] = p.Color; p.Color = color end
	end
	local scale = ch:GetScale()
	local folder = Instance.new("Model")
	folder.Name = "Costume"
	local props = kit.props
	if trait and TRAIT[trait] then props = join(props, { band("Torso", -0.2, 0.3, TRAIT[trait], 0.08) }) end
	for _, pr in props do
		local limb = ch:FindFirstChild(pr.limb)
		if not (limb and limb:IsA("BasePart")) then continue end
		local p = Instance.new("Part")
		p.Name = pr.name or "Prop"
		p.Shape = pr.shape or Enum.PartType.Block
		p.Size, p.Color = pr.size * scale, pr.color
		p.Material = if pr.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, not pr.neon
		local r = pr.rot or Vector3.zero
		local c0 = CFrame.new(pr.at * scale) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
		p.CFrame = limb.CFrame * c0
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = limb, p, c0, p
		p.Parent = folder
	end
	for _, md in kit.models or {} do
		local limb = ch:FindFirstChild(md.limb)
		if not (limb and limb:IsA("BasePart")) then continue end
		local r = md.rot or Vector3.zero
		Props.attach(md.name, limb, CFrame.new(md.at) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z)), scale, folder, md.prefix)
	end
	folder.Parent = ch
end

return Costumes
