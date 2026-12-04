--!strict
-- Visual-only effects driven by replicated attributes: Doom's Laser Beam (every client draws it from LaserDir).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)

local CombatFx = {}
local beams: { [Model]: Part } = {}

function CombatFx.Start()
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		-- Arcane Chains: an orange outline on anyone stunned
		for _, m in CollectionService:GetTagged("SurvivorUnit") do
			local h = m:FindFirstChild("ChainHighlight")
			if m:GetAttribute("Rooted") and not h then
				local hl = Instance.new("Highlight")
				hl.Name, hl.FillTransparency, hl.OutlineColor, hl.FillColor = "ChainHighlight", 0.7, Color3.fromRGB(255, 140, 0), Color3.fromRGB(255, 140, 0)
				hl.Parent = m
			elseif not m:GetAttribute("Rooted") and h then
				h:Destroy()
			end
		end
		for _, m in CollectionService:GetTagged("DoomUnit") do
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
				beam.Size = Vector3.new(0.9, 0.9, len)
				beam.CFrame = CFrame.lookAt(origin, to) * CFrame.new(0, 0, -len / 2)
				beam.Parent = workspace
			elseif beam then
				beam.Parent = nil
			end
		end
	end)
end

return CombatFx
