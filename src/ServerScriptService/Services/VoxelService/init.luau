--!strict
-- Server-authoritative destruction. Tagged "Destructible" Parts are split into voxel-sized anchored Parts
-- (collision + hit detection stay real and server-owned). Debris is purely client-side (see VoxelRenderer).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local VoxelGrid = require(script.VoxelGrid)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local AntiCheat = require(script.Parent.AntiCheatService)

local VoxelService = {}
local folder: Folder
local hp: { [BasePart]: number } = {}
local isCore: { [BasePart]: boolean } = {}
local coreLeft = 0
local coreFired = false
local sources: { BasePart } = {} -- pristine clones, used by reset()
local queue: { BasePart } = {}
local queued: { [BasePart]: boolean } = {}
local coreHandlers: { () -> () } = {}

local function voxelize(src: BasePart)
	local v = src:GetAttribute("VoxelSize") or Config.Voxel.Size
	local cellHp = src:GetAttribute("HpOverride") or Config.Voxel.WallHp
	local core = CollectionService:HasTag(src, "CastleCore")
	for _, c in VoxelGrid.cells(src.Size.X, src.Size.Y, src.Size.Z, v) do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = Vector3.new(c.sx, c.sy, c.sz)
		p.CFrame = src.CFrame * CFrame.new(c.x, c.y, c.z)
		p.Color, p.Material = src.Color, src.Material
		hp[p] = cellHp
		if core then isCore[p] = true; coreLeft += 1 end
		p.Parent = folder
	end
end

function VoxelService.onCoreDestroyed(fn: () -> ()) table.insert(coreHandlers, fn) end

-- Damage falls off linearly with distance to the voxel's surface (approximated from its centre).
function VoxelService.damageSphere(pos: Vector3, radius: number, dmg: number, _source: any): number -- returns voxels newly marked to break
	local broken = 0
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	for _, part in workspace:GetPartBoundsInRadius(pos, radius, params) do
		local left = hp[part]
		if left and not queued[part] then
			local d = math.max(0, (part.Position - pos).Magnitude - part.Size.Magnitude / 2)
			left -= VoxelGrid.falloff(d, radius, dmg)
			hp[part] = left
			if left <= 0 then queued[part] = true; table.insert(queue, part); broken += 1 end
		end
	end
	return broken
end

function VoxelService.reset()
	folder:SetAttribute("Quiet", true) -- tells clients not to spawn debris for the wipe
	folder:ClearAllChildren()
	table.clear(hp); table.clear(isCore); table.clear(queue); table.clear(queued)
	coreLeft, coreFired = 0, false
	for _, s in sources do voxelize(s:Clone()) end
	task.delay(1, function() folder:SetAttribute("Quiet", nil) end)
end

function VoxelService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Voxels"
	folder.Parent = workspace
	if Config.Voxel.TestCastle then require(script.TestCastle)() end
	-- Dev-only: lets you test destruction by pressing G. Never active in a live server.
	if RunService:IsStudio() then
		NetWorkEvents.Debug.Blast.OnServerEvent:Connect(function(player: Player, pos: Vector3)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and AntiCheat.withinRange(pos, root.Position, 500) then
				local b = Config.Voxel.DebugBlast
				VoxelService.damageSphere(pos, b.Radius, b.Damage, player)
			end
		end)
	end
	for _, p in CollectionService:GetTagged("Destructible") do
		if p:IsA("Part") then
			table.insert(sources, p:Clone())
			voxelize(p)
			p:Destroy()
		end
	end
end

function VoxelService.Tick(_, _dt: number)
	local t0 = os.clock()
	while #queue > 0 and (os.clock() - t0) * 1000 < Config.Voxel.BudgetMs do
		local part = table.remove(queue) :: BasePart
		hp[part], queued[part] = nil, nil
		if isCore[part] then
			isCore[part] = nil
			coreLeft -= 1
			if coreLeft == 0 and not coreFired then
				coreFired = true
				for _, fn in coreHandlers do task.spawn(fn) end
			end
		end
		part:Destroy()
	end
	-- Void: falling out of the world eliminates the hero (also covers destroyed floors).
	local combat = script.Parent:FindFirstChild("CombatService")
	if not combat then return end
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and root.Position.Y < Config.Voxel.VoidY then
			require(combat :: ModuleScript).damage(plr.Character :: Model, 1e6, "Void")
		end
	end
end

return VoxelService
