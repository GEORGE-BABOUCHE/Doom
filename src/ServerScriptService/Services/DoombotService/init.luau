--!strict
-- Server-only Doombots: dt-driven spawning, time-sliced AI (Idle/Chase/Attack), shared combat pipeline.
-- Bots are plain R6 humanoids registered with CombatService, so limb damage/injuries apply to them.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local MapPoint = require(ReplicatedStorage.Modules.Shared.MapPoint)
local CombatService = require(script.Parent.CombatService)
local Costumes = require(game:GetService("ServerScriptService").Modules.Costumes)
local SpawnScheduler = require(script.SpawnScheduler)

local C = Config.Doombot
local DoombotService = {}

type Bot = {
	model: Model, hum: Humanoid, root: BasePart,
	nextThink: number, lastAttack: number,
	waypoints: { PathWaypoint }?, wp: number, pathAt: number, pathing: boolean,
}

local bots: { Bot } = {}
local byModel: { [Model]: Bot } = {}
local cursor = 1
local scheduler = SpawnScheduler.new()
local active = false
local level = 1
local template: Model?
local folder: Folder
local pathJobs = 0
local killedHandlers: { (Model, any) -> () } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- Spawning is OFF until the round flow (Step 5) turns it on during Combat.
function DoombotService.setActive(on: boolean) active = on end
function DoombotService.isActive(): boolean return active end
function DoombotService.setLevel(n: number) level = math.max(1, n) end
function DoombotService.onKilled(fn: (Model, any) -> ()) table.insert(killedHandlers, fn) end

local function remove(b: Bot)
	byModel[b.model] = nil
	local i = table.find(bots, b)
	if i then table.remove(bots, i); if cursor > i then cursor -= 1 end end
end

function DoombotService.clear()
	for _, b in table.clone(bots) do remove(b); b.model:Destroy() end
end

-- A random hatch: any Part or Model tagged "DoomHatches" (per map, placed in Studio), see Shared/MapPoint.
function DoombotService.hatch(): Vector3 return MapPoint("DoomHatches", C.FallbackSpawn) end

local function spawnBot()
	if not template then return end
	local m = template:Clone()
	m.Name = "Doombot"
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.WalkSpeed = C.WalkSpeed
	Costumes.apply(m, "Doombot")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:PivotTo(CFrame.new(DoombotService.hatch()))
	m.Parent = folder
	root:SetNetworkOwner(nil) -- server simulates bots: no client can cheat their physics
	CombatService.register(m, C.Hp, "Bot")
	CollectionService:AddTag(m, "BotUnit") -- clients animate tagged bodies (CharacterAnim), like player Doombots (ConversionService)
	local b: Bot = { model = m, hum = hum, root = root, nextThink = 0, lastAttack = 0, waypoints = nil, wp = 1, pathAt = 0, pathing = false }
	table.insert(bots, b)
	byModel[m] = b
end

function DoombotService.summon(n: number)
	for _ = 1, math.min(n, C.Cap - #bots) do spawnBot() end
end

local function nearestHero(from: Vector3): (Model?, BasePart?)
	local best, bestRoot, bestD = nil, nil, C.AggroRange
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if ch and r and h and h.Health > 0 then
			local d = (r.Position - from).Magnitude
			if d < bestD then best, bestRoot, bestD = ch, r, d end
		end
	end
	return best, bestRoot
end

local function repath(b: Bot, goal: Vector3)
	if b.pathing or pathJobs >= C.MaxPathJobs then return end
	b.pathing, pathJobs = true, pathJobs + 1
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(path.ComputeAsync, path, b.root.Position, goal)
		if ok and path.Status == Enum.PathStatus.Success then
			b.waypoints, b.wp = path:GetWaypoints(), 2
		else
			b.waypoints = nil
		end
		b.pathAt, b.pathing, pathJobs = os.clock(), false, pathJobs - 1
	end)
end

local function think(b: Bot, now: number)
	if b.hum.Health <= 0 then return end
	local hero, hroot = nearestHero(b.root.Position)
	if not (hero and hroot) then return end
	local pos = b.root.Position
	if (hroot.Position - pos).Magnitude <= C.AttackRange then
		b.hum:MoveTo(pos)
		if now - b.lastAttack >= C.AttackCooldown then
			b.lastAttack = now
			CombatService.damage(hero, C.AttackDamage, b.model, { bleed = "Light" })
		end
		return
	end
	params.FilterDescendantsInstances = { folder, hero }
	if not workspace:Raycast(pos, hroot.Position - pos, params) then
		b.waypoints = nil
		b.hum:MoveTo(hroot.Position) -- clear line of sight: walk straight
		return
	end
	-- Blocked (e.g. a wall): follow a path, recomputed at most every RepathSeconds so destroyed voxels get noticed.
	if not b.waypoints or now - b.pathAt > C.RepathSeconds then repath(b, hroot.Position) end
	local wps = b.waypoints
	local w = wps and wps[b.wp]
	if wps and w then
		b.hum:MoveTo(w.Position)
		if (w.Position - pos).Magnitude < 4 then
			if w.Action == Enum.PathWaypointAction.Jump then b.hum.Jump = true end
			b.wp += 1
		end
	else
		b.hum:MoveTo(hroot.Position)
	end
end

function DoombotService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Doombots"
	folder.Parent = workspace
	CombatService.onDied(function(model: Model, killer: any)
		local b = byModel[model]
		if not b then return end
		remove(b)
		Debris:AddItem(model, 3)
		for _, fn in killedHandlers do task.spawn(fn, model, killer) end
	end)
	task.spawn(function() -- CreateHumanoidModel yields; don't hold up other services' Start
		template = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
		;(template :: Model).PrimaryPart = (template :: Model):FindFirstChild("HumanoidRootPart") :: BasePart -- R6 models come with the Head as pivot; PivotTo/ScaleTo must work from the root like a real character
	end)
end

function DoombotService.Tick(_, dt: number)
	if active then
		for _ = 1, SpawnScheduler.step(scheduler, dt, C.SpawnInterval / level, #bots, C.Cap) do spawnBot() end
	end
	local now, n = os.clock(), #bots
	for _ = 1, math.min(C.PerFrame, n) do
		if cursor > #bots then cursor = 1 end
		local b = bots[cursor]
		if not b then break end
		cursor += 1
		if not b.model.Parent or b.root.Position.Y < Config.Voxel.VoidY then
			remove(b); b.model:Destroy() -- void/cleanup: silent, no kill event
		elseif now >= b.nextThink and not CombatService.isRagdolled(b.model) then -- launched: no walking or hitting until it gets up
			b.nextThink = now + 1 / C.ThinkHz
			local ok, err = pcall(think, b, now)
			if not ok then warn("[Doombot]", err) end
		end
	end
end

return DoombotService
