--!strict
-- Round loop: Lobby -> Prep -> Combat -> Resolution -> Rewards -> Lobby. Roles: "Doom" (1 player, needs 2+ players) / "Soldier".
-- Survivors win by defeating Doom; Doom wins by eliminating every Survivor (human or AI). Timer expiry = Draw (GDD undefined).
-- Keeps the old Replica token so TimerHandler still works.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Replica = require(ReplicatedStorage.Packages.Replica).Server
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Phases = require(script.Phases)
local CombatService = require(script.Parent.CombatService)
local DoomService = require(script.Parent.DoomService)
local DoombotService = require(script.Parent.DoombotService)
local SoldierService = require(script.Parent.SoldierService)
local VoxelService = require(script.Parent.VoxelService)
local HeroService = require(script.Parent.HeroService)

local R = Config.Round
local RoundService = {}

local phase = "Lobby"
local elapsed = 0
local winner: string? = nil
local lastDoom: Player? = nil
local doomEver, survivorsEver = false, false
local abortPrep = false
local endedHandlers: { (string) -> () } = {}

local replica = Replica.New({
	Token = Replica.Token("GameServiceData"),
	Data = { startTime = 0, timerDuration = 0, state = "Lobby" },
})

function RoundService.getPhase(): string return phase end
function RoundService.onRoundEnded(fn: (string) -> ()) table.insert(endedHandlers, fn) end

local function paint(ch: Model, color: Color3)
	for _, d in ch:GetDescendants() do if d:IsA("BasePart") then d.Color = color end end
end

-- Spawns the player's character for their current role and registers it with the combat/kit services.
local function spawnPlayer(p: Player)
	task.spawn(function()
		p:LoadCharacter()
		local ch = p.Character
		if not ch then return end
		if p:GetAttribute("Role") == "Doom" then
			ch:PivotTo(CFrame.new(R.DoomSpawn))
			ch:ScaleTo(Config.Doom.Scale) -- placeholder: Doom is big
			paint(ch, Color3.fromRGB(90, 30, 140)) -- placeholder look
			CombatService.register(ch, Config.Doom.Hp, "Doom", Config.Doom.WalkSpeed)
			DoomService.onSpawn(ch)
		else
			ch:PivotTo(CFrame.new(R.SurvivorSpawn))
			CombatService.register(ch, Config.Soldier.Hp, "Survivor", Config.Soldier.WalkSpeed)
			SoldierService.refill(ch)
			HeroService.equip(p) -- picked hero (if any) replaces the plain Soldier registration
		end
	end)
end

local function assignRoles()
	local list = Players:GetPlayers()
	local doom: Player? = nil
	if #list >= 2 then
		-- shortcut: random but never the same player twice in a row; the GDD priority system comes with match flow.
		local pool = table.clone(list)
		local i = lastDoom and table.find(pool, lastDoom)
		if i then table.remove(pool, i) end
		doom = pool[math.random(1, #pool)]
		lastDoom = doom
	end
	for _, p in list do p:SetAttribute("Role", if p == doom then "Doom" else "Soldier") end
end

local function enter(newPhase: string)
	phase, elapsed = newPhase, 0
	local dur = if newPhase == "Prep" then R.PrepSeconds elseif newPhase == "Combat" then R.CombatSeconds
		elseif newPhase == "Resolution" then R.ConclusionSeconds elseif newPhase == "Rewards" then R.RewardsSeconds else 0
	workspace:SetAttribute("Phase", newPhase)
	replica:Set({ "state" }, newPhase)
	replica:Set({ "timerDuration" }, dur)
	replica:Set({ "startTime" }, workspace:GetServerTimeNow())
	DoombotService.setActive(false) -- wave bots are not part of the GDD design

	if newPhase == "Lobby" then
		VoxelService.reset()
		winner, doomEver, survivorsEver = nil, false, false
		for _, p in Players:GetPlayers() do p:SetAttribute("Role", nil); p:SetAttribute("HeroPick", nil); spawnPlayer(p) end -- picks are per round
	elseif newPhase == "Prep" then
		assignRoles()
		for _, p in Players:GetPlayers() do spawnPlayer(p) end
	elseif newPhase == "Combat" then
		doomEver, survivorsEver = false, false
		DoomService.applyScaling(HeroService.heroCount()) -- GDD 14: Doom scales with the heroes picked in Prep
	elseif newPhase == "Resolution" then
		NetWorkEvents.Round.Result:FireAllClients(winner or "Draw")
		for _, fn in endedHandlers do task.spawn(fn, winner or "Draw") end
	end
end

-- Dev/admin hooks (AdminService is the only caller; Studio only).
function RoundService.force(name: string)
	if phase == "Lobby" and name ~= "Lobby" then enter("Prep") end -- assigns roles + spawns first
	if name ~= "Prep" or phase ~= "Prep" then enter(name) end
end

function RoundService.finish(who: string)
	if phase == "Combat" and not winner then winner = who end
end

function RoundService.setRole(p: Player, role: string)
	p:SetAttribute("Role", role)
	spawnPlayer(p)
end

function RoundService.Start()
	game:GetService("StarterPlayer").EnableMouseLockOption = false -- the default shift lock sits on Shift (sprint/run/dash); ShiftLock.luau is the Alt version
	Players.CharacterAutoLoads = false -- we decide when characters (re)spawn: none during Combat
	replica:Replicate()
	local function track(p: Player)
		p.CharacterAdded:Connect(function(ch)
			local hum = ch:WaitForChild("Humanoid") :: Humanoid
			hum.Died:Connect(function()
				if phase ~= "Combat" then task.delay(R.RespawnDelay, function() if p.Parent then spawnPlayer(p) end end) end
			end)
		end)
		if phase == "Prep" then p:SetAttribute("Role", "Soldier") end -- late joiner is a Soldier, not a role-less fighter
		if phase ~= "Combat" then spawnPlayer(p) else require(script.Parent.ConversionService).convertNow(p) end -- joiners during Combat enter as Doombots
	end
	Players.PlayerAdded:Connect(track)
	for _, p in Players:GetPlayers() do track(p) end
	Players.PlayerRemoving:Connect(function(p)
		if p:GetAttribute("Role") == "Doom" and phase == "Prep" then abortPrep = true end -- no Doom: restart from Lobby
	end)
	workspace:SetAttribute("Phase", phase)
end

function RoundService.Tick(_, dt: number)
	elapsed += dt
	if phase == "Combat" and not winner and not workspace:GetAttribute("DebugNoEnd") then -- DebugNoEnd: admin toggle so tests are not cut short
		if CombatService.count("Doom", false) > 0 then doomEver = true end
		if CombatService.count("Survivor", false) > 0 then survivorsEver = true end
		winner = Phases.winner({
			timeLeft = R.CombatSeconds - elapsed, doomEver = doomEver, doomAlive = CombatService.count("Doom", true) > 0,
			survivorsEver = survivorsEver, survivorsAlive = CombatService.count("Survivor", true),
		})
	end
	local nxt = Phases.next(phase, elapsed, R, #Players:GetPlayers(), winner)
	if abortPrep then abortPrep = false; nxt = if phase == "Prep" then "Lobby" else nxt end
	if nxt then enter(nxt) end
end

return RoundService
