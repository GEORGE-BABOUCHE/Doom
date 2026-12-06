--!strict
-- Visual-only effects driven by replicated attributes, in Doom's gamma green (Vfx.COL.Doom):
--  * Laser: an eye beam sized like its hitbox, a soft outer glow around a white-hot core that flickers, a glow at the
--    eyes, a flash + spark spray where it lands;
--  * Blast (BlastSeq): a flat shockwave ring at the feet, a flash and dust (Vfx);
--  * Arcane Chains: a green chain line Doom -> victim and a green outline on anyone rooted.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local Vfx = require(script.Parent.Vfx)

local CombatFx = {}
type Beam = { glow: Part, core: Part, spot: Part, eye: Part, sparks: ParticleEmitter }
local beams: { [Model]: Beam } = {}
local chainLines: { [Model]: Part } = {}
local watched: { [Model]: boolean } = {}
local GREEN, CORE = Vfx.COL.Doom, Vfx.COL.DoomCore

local function neon(shape: Enum.PartType, color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, color, transparency
	return p
end

-- Blast: a shockwave ring spreading to the real blast radius at Doom's feet, a flash, dust.
local function shockwave(m: Model)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local r = Config.Doom.Blast.OuterRadius * (if (m:GetAttribute("OverloadUntil") or 0) > workspace:GetServerTimeNow() then Config.Doom.Overload.BlastRadiusMult else 1)
	local s = m:GetScale()
	local base = root.Position - Vector3.new(0, 2.9 * s, 0)
	Vfx.ring(base, Vector3.yAxis, r, GREEN, 0.5)
	Vfx.flash(root.Position, GREEN, r * 0.45, 0.3)
	Vfx.dust(base, s, 18)
end

local function newBeam(): Beam
	local spot = neon(Enum.PartType.Ball, GREEN, 0.2)
	local a = Instance.new("Attachment")
	a.Parent = spot
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence = Vfx.TEX.spark, ColorSequence.new(CORE, GREEN), 1, 0
	e.Size = NumberSequence.new(0.6, 0.1)
	e.Transparency = NumberSequence.new(0, 1)
	e.Lifetime, e.Speed, e.SpreadAngle, e.Drag = NumberRange.new(0.2, 0.35), NumberRange.new(12, 26), Vector2.new(75, 75), 3
	e.Acceleration, e.Rate, e.EmissionDirection = Vector3.new(0, -25, 0), 70, Enum.NormalId.Front
	e.Parent = a
	return { glow = neon(Enum.PartType.Block, GREEN, 0.62), core = neon(Enum.PartType.Block, CORE, 0), spot = spot, eye = neon(Enum.PartType.Ball, GREEN, 0.15), sparks = e }
end

function CombatFx.Start()
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		-- Arcane Chains: a green chain line Doom -> victim, a green outline on anyone rooted
		local doom = CollectionService:GetTagged("DoomUnit")[1]
		local doomRoot = doom and doom:FindFirstChild("HumanoidRootPart") :: BasePart?
		for _, m in CollectionService:GetTagged("SurvivorUnit") do
			local h = m:FindFirstChild("ChainHighlight")
			local line, vRoot = chainLines[m :: Model], m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if m:GetAttribute("Rooted") and doomRoot and vRoot then
				if not line then
					line = neon(Enum.PartType.Block, GREEN, 0.15)
					assert(line)
					chainLines[m :: Model] = line
				end
				local len = (vRoot.Position - doomRoot.Position).Magnitude
				local pulse = 0.3 + 0.08 * math.sin(os.clock() * 18)
				line.Size = Vector3.new(pulse, pulse, len)
				line.CFrame = CFrame.lookAt(doomRoot.Position, vRoot.Position) * CFrame.new(0, 0, -len / 2)
				line.Parent = workspace
			elseif line then
				line.Parent = nil
			end
			if m:GetAttribute("Rooted") and not h then
				local hl = Instance.new("Highlight")
				hl.Name, hl.FillTransparency, hl.OutlineColor, hl.FillColor = "ChainHighlight", 0.7, GREEN, GREEN
				hl.Parent = m
			elseif not m:GetAttribute("Rooted") and h then
				h:Destroy()
			end
		end
		for _, m in CollectionService:GetTagged("DoomUnit") do
			if not watched[m :: Model] then
				watched[m :: Model] = true
				m:GetAttributeChangedSignal("BlastSeq"):Connect(function() shockwave(m :: Model) end)
				m.Destroying:Once(function()
					watched[m :: Model] = nil
					local b = beams[m :: Model]
					if b then b.glow:Destroy(); b.core:Destroy(); b.spot:Destroy(); b.eye:Destroy(); beams[m :: Model] = nil end
				end)
			end
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			local head = m:FindFirstChild("Head") :: BasePart?
			local dir = m:GetAttribute("LaserDir")
			local beam = beams[m :: Model]
			if root and typeof(dir) == "Vector3" and (m:GetAttribute("LaserUntil") or 0) > now then
				local s = m:GetScale()
				-- from the eyes (the mask's glowing slits)
				local origin = if head then head.Position + head.CFrame.LookVector * 0.7 * s + head.CFrame.UpVector * 0.12 * s else root.Position + Vector3.new(0, 1.5, 0)
				local params = RaycastParams.new()
				params.FilterDescendantsInstances = { m }
				local hit = workspace:Raycast(origin, dir * Config.Doom.Laser.Range, params)
				local to = if hit then hit.Position else origin + dir * Config.Doom.Laser.Range
				if not beam then
					beam = newBeam()
					beams[m :: Model] = beam
				end
				assert(beam)
				local len = (to - origin).Magnitude
				local w = Config.Doom.Laser.Radius * s * 2 -- same width as the server spherecast
				local flick = 0.85 + math.random() * 0.3
				local cf = CFrame.lookAt(origin, to) * CFrame.new(0, 0, -len / 2)
				beam.glow.Size, beam.glow.CFrame = Vector3.new(w * 1.5, w * 1.5, len), cf
				beam.core.Size, beam.core.CFrame = Vector3.new(w * 0.5 * flick, w * 0.5 * flick, len), cf
				beam.eye.Size, beam.eye.Position = Vector3.one * w * 0.6 * flick, origin
				beam.glow.Parent, beam.core.Parent, beam.eye.Parent = workspace, workspace, workspace
				beam.spot.Size = Vector3.one * w * (2 + math.random() * 1.2)
				beam.spot.CFrame = CFrame.lookAt(to, to - dir) -- sparks spray back out of the surface
				beam.spot.Transparency = 0.15 + math.random() * 0.3
				beam.spot.Parent = if hit then workspace else nil
				beam.sparks.Enabled = hit ~= nil
			elseif beam then
				beam.glow.Parent, beam.core.Parent, beam.spot.Parent, beam.eye.Parent = nil, nil, nil, nil
			end
		end
	end)
end

return CombatFx
