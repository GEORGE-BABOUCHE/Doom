--!strict
-- Cosmetic debris only. When the server destroys a voxel, the client sees it leave workspace.Voxels and
-- throws a few pooled, local, unreplicated fragments. Zero network cost; never synced between players.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local D = Config.Voxel.Debris

local VoxelRenderer = {}
local pool: { BasePart } = {}
local active: { { part: BasePart, age: number } } = {}
local container = Instance.new("Folder")
container.Name = "VoxelDebris"

local function take(): BasePart
	local p = table.remove(pool)
	if p then return p end
	p = Instance.new("Part")
	p.CanTouch, p.CanQuery = false, false
	return p
end

local function release(e: { part: BasePart, age: number })
	e.part.Anchored = true
	e.part.Parent = nil
	table.insert(pool, e.part)
end

local function spawnDebris(src: BasePart)
	local cam = workspace.CurrentCamera
	-- Also filters stream-out removals: those are far from the camera.
	if not cam or (src.Position - cam.CFrame.Position).Magnitude > D.MaxDist then return end
	for _ = 1, D.PerCell do
		if #active >= D.Max then release(table.remove(active, 1) :: any) end
		local p = take()
		p.Size = src.Size * 0.5
		p.CFrame = src.CFrame * CFrame.new((math.random() - 0.5) * src.Size.X, (math.random() - 0.5) * src.Size.Y, (math.random() - 0.5) * src.Size.Z)
		p.Color, p.Material = src.Color, src.Material
		p.Anchored = false
		p.AssemblyLinearVelocity = Vector3.new(math.random() - 0.5, 0.6, math.random() - 0.5).Unit * 18
		p.Parent = container
		table.insert(active, { part = p, age = 0 })
	end
end

function VoxelRenderer.Start()
	container.Parent = workspace
	if RunService:IsStudio() then -- dev-only: G = blast where the mouse points (server ignores it outside Studio)
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed or input.KeyCode ~= Enum.KeyCode.G then return end
			local cam, char = workspace.CurrentCamera, Players.LocalPlayer.Character
			if not (cam and char) then return end
			local m = UserInputService:GetMouseLocation()
			local ray = cam:ViewportPointToRay(m.X, m.Y)
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { char }
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
			if hit then NetWorkEvents.Debug.Blast:FireServer(hit.Position) end
		end)
	end
	RunService.Heartbeat:Connect(function(dt: number)
		for i = #active, 1, -1 do
			local e = active[i]
			e.age += dt
			if e.age >= D.Life then release(e); table.remove(active, i) end
		end
	end)
	task.spawn(function()
		local folder = workspace:WaitForChild("Voxels")
		folder.ChildRemoved:Connect(function(part)
			if part:IsA("BasePart") and not folder:GetAttribute("Quiet") then spawnDebris(part) end
		end)
	end)
end

return VoxelRenderer
