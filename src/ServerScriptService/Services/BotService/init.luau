--!strict
-- Solo-test opponents (placeholder AI, not a GDD feature): AI Soldiers that keep range and shoot Doom through the
-- normal rifle path, and a static Dummy Doom to shoot at when you play a Soldier. Spawned from the admin panel.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local MapPoint = require(ReplicatedStorage.Modules.Shared.MapPoint)
local CombatService = require(script.Parent.CombatService)
local Costumes = require(game:GetService("ServerScriptService").Modules.Costumes)
local SoldierService = require(script.Parent.SoldierService)

local B = Config.Bots
local BotService = {}

type Bot = { model: Model, hum: Humanoid, root: BasePart, nextThink: number, strafe: number, target: Model? }
local bots: { Bot } = {}
local template: Model?
local soldiers: Folder
local dummies: { Model } = {}


local function make(name: string): Model?
	if not template then return nil end
	local m = template:Clone()
	m.Name = name
	return m
end

-- Spawn on a ring around Doom when one exists (so the fight starts in sight), else at the survivor spawn.
local function spawnAround(i: number, n: number): Vector3
	local doom = CombatService.inRadius("Doom", Vector3.zero, 1e6)[1]
	if not doom then return MapPoint("SurvivorSpawn", Config.Round.SurvivorSpawn) + Vector3.new((i - 1) * 4 - n * 2, 0, 0) end
	local c = doom:GetPivot().Position
	-- the real map: try rings from KeepDistance inward; the floor is found by a ray down from Doom's height (characters excluded)
	-- and the spot must have room for a body (not inside a wall or pillar)
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { soldiers, doom }
	local op = OverlapParams.new()
	op.FilterType, op.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { soldiers, doom }
	for _, r in { B.KeepDistance, B.KeepDistance * 0.6, B.KeepDistance * 0.3, 6 } do
		for k = 0, 5 do
			local a = (i / n + k / 6) * math.pi * 2
			local from = c + Vector3.new(math.cos(a) * r, 8, math.sin(a) * r)
			local hit = workspace:Raycast(from, Vector3.new(0, -60, 0), rp)
			if hit and hit.Normal.Y > 0.7 then
				local pos = hit.Position + Vector3.new(0, 3, 0)
				local blocked = false
				for _, h in workspace:GetPartBoundsInBox(CFrame.new(pos + Vector3.new(0, 0.5, 0)), Vector3.new(2, 5, 2), op) do
					if h.CanCollide then blocked = true; break end
				end
				if not blocked then return pos end
			end
		end
	end
	return MapPoint("SurvivorSpawn", Config.Round.SurvivorSpawn) + Vector3.new((i - 1) * 4 - n * 2, 0, 0)
end

function BotService.spawnSoldiers(n: number)
	for i = 1, n do
		local m = make("AI Soldier")
		if not m then return end
		local hum, root = m:FindFirstChildOfClass("Humanoid") :: Humanoid, m:FindFirstChild("HumanoidRootPart") :: BasePart
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		Costumes.apply(m, "Soldier")
		m:PivotTo(CFrame.new(spawnAround(i, n)))
		m.Parent = soldiers
		root:SetNetworkOwner(nil)
		CombatService.register(m, Config.Soldier.Hp, "Survivor", Config.Soldier.WalkSpeed)
		SoldierService.refill(m, true)
		table.insert(bots, { model = m, hum = hum, root = root, nextThink = 0, strafe = if i % 2 == 0 then 1 else -1, target = nil })
	end
end

-- Static Doom stand-in: lets you test the Soldier kit alone.
function BotService.spawnDummyDoom(at: Vector3?)
	local m = make("Dummy Doom")
	if not m then return end
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:ScaleTo(B.DummyDoomScale)
	Costumes.apply(m, "Doom")
	m:PivotTo(CFrame.new(at or (MapPoint("DoomSpawn", Config.Round.DoomSpawn) + Vector3.new(0, 1, 0))))
	m.Parent = soldiers
	;(m:FindFirstChild("HumanoidRootPart") :: BasePart).Anchored = true
	CombatService.register(m, Config.Doom.Hp, "Doom", 0)
	table.insert(dummies, m)
end

function BotService.clear()
	for _, b in bots do b.model:Destroy() end
	table.clear(bots)
	for _, m in dummies do m:Destroy() end
	table.clear(dummies)
end

function BotService.Start()
	soldiers = Instance.new("Folder")
	soldiers.Name = "TestBots"
	soldiers.Parent = workspace
	CombatService.onDied(function(model: Model)
		for i, b in bots do
			if b.model == model then table.remove(bots, i); Debris:AddItem(model, 3); return end
		end
		local i = table.find(dummies, model)
		if i then table.remove(dummies, i); Debris:AddItem(model, 3) end
	end)
	task.spawn(function()
		template = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
		;(template :: Model).PrimaryPart = (template :: Model):FindFirstChild("HumanoidRootPart") :: BasePart -- R6 models come with the Head as pivot; PivotTo/ScaleTo must work from the root like a real character
	end)
end

function BotService.Tick(_, _dt: number)
	local now = os.clock()
	for _, b in bots do
		if not CombatService.isAlive(b.model) then continue end
		if now >= b.nextThink then
			b.nextThink = now + 1 / B.ThinkHz
			local pos = b.root.Position
			local best, bestD = nil, 1e9
			for _, d in CombatService.inRadius("Doom", pos, 600) do
				local dist = (d:GetPivot().Position - pos).Magnitude
				if dist < bestD then best, bestD = d, dist end
			end
			b.target = best
			if best then
				local tp = best:GetPivot().Position
				local flat = Vector3.new(tp.X - pos.X, 0, tp.Z - pos.Z)
				local dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
				local side = Vector3.new(-dir.Z, 0, dir.X) * b.strafe * 8
				if bestD > B.KeepDistance + 10 then b.hum:MoveTo(pos + dir * 12)
				elseif bestD < B.KeepDistance - 10 then b.hum:MoveTo(pos - dir * 12 + side)
				else b.hum:MoveTo(pos + side) end
				if math.random() < 0.15 then b.strafe = -b.strafe end
			end
		end
		local t = b.target
		if t and CombatService.isAlive(t) then
			local origin = b.root.Position + Vector3.new(0, 1.5, 0)
			local aimAt = t:GetPivot().Position
			local d = aimAt - origin
			if d.Magnitude > 1 and d.Magnitude < 250 then SoldierService.shoot(b.model, origin, d.Unit) end
		end
	end
end

return BotService
