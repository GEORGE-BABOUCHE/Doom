--!strict
-- Visual-only effects driven by replicated attributes: Doom's Laser (beam sized like its hitbox + impact glow), Blast shockwave, chain line.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)

local CombatFx = {}
local beams: { [Model]: Part } = {}
local impacts: { [Model]: Part } = {}
local chainLines: { [Model]: Part } = {}
local watched: { [Model]: boolean } = {}

local function glow(size: number, color: Color3): Part
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Enum.PartType.Ball, Vector3.one * size, true, false, false, false, false
	p.Material, p.Color = Enum.Material.Neon, color
	return p
end

-- Blast: an expanding translucent shell at Doom's feet, fading as it reaches the real blast radius.
local function shockwave(m: Model)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local r = Config.Doom.Blast.OuterRadius * (if (m:GetAttribute("OverloadUntil") or 0) > workspace:GetServerTimeNow() then Config.Doom.Overload.BlastRadiusMult else 1)
	local p = glow(2, Color3.fromRGB(255, 150, 60))
	p.Position, p.Transparency = root.Position, 0.35
	p.Parent = workspace
	local t = TweenService:Create(p, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * r * 2, Transparency = 1 })
	t.Completed:Once(function() p:Destroy() end)
	t:Play()
end

function CombatFx.Start()
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		-- Arcane Chains: an orange outline on anyone stunned
		local doom = CollectionService:GetTagged("DoomUnit")[1]
		local doomRoot = doom and doom:FindFirstChild("HumanoidRootPart") :: BasePart?
		for _, m in CollectionService:GetTagged("SurvivorUnit") do
			local h = m:FindFirstChild("ChainHighlight")
			local line, vRoot = chainLines[m :: Model], m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if m:GetAttribute("Rooted") and doomRoot and vRoot then -- chain line Doom -> victim
				if not line then
					line = glow(1, Color3.fromRGB(255, 140, 0))
					assert(line)
					line.Shape = Enum.PartType.Block
					chainLines[m :: Model] = line
				end
				local len = (vRoot.Position - doomRoot.Position).Magnitude
				line.Size = Vector3.new(0.35, 0.35, len)
				line.CFrame = CFrame.lookAt(doomRoot.Position, vRoot.Position) * CFrame.new(0, 0, -len / 2)
				line.Parent = workspace
			elseif line then
				line.Parent = nil
			end
			if m:GetAttribute("Rooted") and not h then
				local hl = Instance.new("Highlight")
				hl.Name, hl.FillTransparency, hl.OutlineColor, hl.FillColor = "ChainHighlight", 0.7, Color3.fromRGB(255, 140, 0), Color3.fromRGB(255, 140, 0)
				hl.Parent = m
			elseif not m:GetAttribute("Rooted") and h then
				h:Destroy()
			end
		end
		for _, m in CollectionService:GetTagged("DoomUnit") do
			if not watched[m :: Model] then
				watched[m :: Model] = true
				m:GetAttributeChangedSignal("BlastSeq"):Connect(function() shockwave(m :: Model) end)
			end
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			local dir = m:GetAttribute("LaserDir")
			local beam = beams[m :: Model]
			if root and typeof(dir) == "Vector3" and (m:GetAttribute("LaserUntil") or 0) > now then
				local origin = root.Position + Vector3.new(0, 1.5, 0)
				local params = RaycastParams.new()
				params.FilterDescendantsInstances = { m }
				local hit = workspace:Raycast(origin, dir * Config.Doom.Laser.Range, params)
				local to = if hit then hit.Position else origin + dir * Config.Doom.Laser.Range
				if not beam then
					beam = Instance.new("Part")
					assert(beam)
					beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch = true, false, false, false
					beam.Material, beam.Color = Enum.Material.Neon, Color3.fromRGB(255, 60, 60)
					beams[m :: Model] = beam
				end
				local len = (to - origin).Magnitude
				local w = Config.Doom.Laser.Radius * m:GetScale() * 2 -- same width as the server spherecast
				beam.Size = Vector3.new(w, w, len)
				beam.CFrame = CFrame.lookAt(origin, to) * CFrame.new(0, 0, -len / 2)
				beam.Parent = workspace
				local spot = impacts[m :: Model] or glow(w * 2.2, Color3.fromRGB(255, 220, 120))
				impacts[m :: Model] = spot
				spot.Position, spot.Transparency = to, 0.2 + math.random() * 0.3 -- flicker
				spot.Parent = if hit then workspace else nil
			elseif beam then
				beam.Parent = nil
				if impacts[m :: Model] then impacts[m :: Model].Parent = nil end
			end
		end
	end)
end

return CombatFx
