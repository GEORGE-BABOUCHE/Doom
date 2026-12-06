--!strict
-- Server-authoritative destruction. Tagged "Destructible" Parts stay WHOLE in workspace.Voxels; VoxManager (VoxDestruct, vendored)
-- carves a sphere out of whatever a hit touches at run time (octree + greedy merge), so the map is never pre-subdivided.
-- Debris = the carved-away blocks themselves (server, short-lived, capped). There is no per-voxel HP: a hit's carve radius scales with damage.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local AntiCheat = require(script.Parent.AntiCheatService)
local VoxManager = require(script.Parent.Parent.Modules.VoxManager)

local VoxelService = {}
local folder: Folder
local sources: { BasePart } = {} -- pristine clones, used by reset()
local coreTotal, coreLeft, coreFired = 0, 0, false
local coreHandlers: { () -> () } = {}

local function volume(p: BasePart): number return p.Size.X * p.Size.Y * p.Size.Z end
local shapedParams = OverlapParams.new()
shapedParams.FilterType = Enum.RaycastFilterType.Include

-- Puts a (pristine) map part into the destructible folder, still whole. Blocks are carved; other shapes break whole (no MeshParts/Unions).
local function adopt(src: BasePart)
	src.Anchored = true
	if CollectionService:HasTag(src, "CastleCore") then
		src:SetAttribute("Core", true)
		coreLeft += volume(src)
	end
	src.Parent = folder
end

function VoxelService.onCoreDestroyed(fn: () -> ()) table.insert(coreHandlers, fn) end

-- Carves a sphere. dmg >= Config.Voxel.WallHp removes the whole radius; less carves a proportionally smaller hole.
-- Returns how many map parts were carved (Doom's Overload meter counts a hit on structures).
function VoxelService.damageSphere(pos: Vector3, radius: number, dmg: number, _source: any): number
	local r = radius * math.min(1, dmg / Config.Voxel.WallHp)
	if r < 0.5 then return 0 end
	EasyCast:showSphere(pos, r)
	local hitbox = Instance.new("Part") -- never parented: only used for its shape
	hitbox.Shape, hitbox.Size, hitbox.Position = Enum.PartType.Ball, Vector3.one * r * 2, pos
	local n = VoxManager:voxelize(hitbox, Config.Voxel.Size, nil, true)
	-- the carver splits plain blocks only: wedges (stair tops, corbels, gables), cylinders (fountains) and trusses (ladders) break whole
	for _, p in workspace:GetPartBoundsInRadius(pos, r, shapedParams) do
		if not (p:IsA("Part") and p.Shape == Enum.PartType.Block) then p:Destroy(); n += 1 end
	end
	if n > 0 and coreTotal > 0 and not coreFired then
		local left = 0
		for _, p in folder:GetChildren() do
			if p:IsA("BasePart") and p:GetAttribute("Core") then left += volume(p) end
		end
		if left / coreTotal < 0.001 then
			coreFired = true
			for _, fn in coreHandlers do task.spawn(fn) end
		end
	end
	return n
end

function VoxelService.reset()
	folder:ClearAllChildren()
	coreTotal, coreLeft, coreFired = 0, 0, false
	for _, s in sources do adopt(s:Clone()) end
	coreTotal = coreLeft
end

-- Map-specific lighting: the map's `Lighting` folder holds Lighting property values as attributes (ClockTime, Ambient, FogEnd...)
-- and the effects it uses (Atmosphere, Sky, ColorCorrection, Bloom...): each replaces Lighting's own child of the same class.
local function applyLighting(cfg: Instance)
	for name, value in cfg:GetAttributes() do
		local ok, err = pcall(function() (Lighting :: any)[name] = value end)
		if not ok then warn(`[Voxel] map lighting {name}: {err}`) end
	end
	for _, fx in cfg:GetChildren() do
		for _, old in Lighting:GetChildren() do if old.ClassName == fx.ClassName then old:Destroy() end end
		fx:Clone().Parent = Lighting
	end
end

function VoxelService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Voxels"
	folder.Parent = workspace
	VoxManager:setTarget(folder)
	shapedParams.FilterDescendantsInstances = { folder }
	-- The map is built in Studio and saved in the place (ServerStorage.Maps.<name>: server-only, and Argon never manages ServerStorage);
	-- the selected one is cloned in BEFORE the Destructible parts are adopted below, and its lighting applied.
	-- shortcut: one map per server (Config.Map), loaded at start; switch per round once there are two.
	local maps = ServerStorage:FindFirstChild("Maps")
	local src = maps and maps:FindFirstChild(Config.Map)
	if src then
		local map = src:Clone()
		local light = map:FindFirstChild("Lighting")
		if light then applyLighting(light); light:Destroy() end
		map.Parent = workspace
	else
		warn(`[Voxel] map {Config.Map} not found in ServerStorage.Maps`)
	end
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
		if not p:IsDescendantOf(workspace) then continue end -- only the live map (templates and backups elsewhere carry the tags too)
		if p:IsA("BasePart") and not p:IsA("MeshPart") and not p:IsA("UnionOperation") then
			table.insert(sources, p:Clone())
			adopt(p)
		else
			warn("[Voxel] not destructible (mesh/union), skipped " .. p:GetFullName())
		end
	end
	coreTotal = coreLeft
end

function VoxelService.Tick(_, _dt: number)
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
