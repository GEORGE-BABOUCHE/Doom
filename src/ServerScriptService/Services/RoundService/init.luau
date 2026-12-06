--!strict
-- Round loop: Lobby -> Prep -> Combat -> Resolution -> Rewards -> Lobby. Roles: "Doom" (1 player, needs 2+ players) / "Soldier".
-- Survivors win by defeating Doom; Doom wins by eliminating every Survivor (human or AI). Timer expiry = Draw (GDD undefined).
-- Keeps the old Replica token so TimerHandler still works.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Replica = require(ReplicatedStorage.Packages.Replica).Server
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local MapPoint = require(ReplicatedStorage.Modules.Shared.MapPoint)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Phases = require(script.Phases)
local CombatService = require(script.Parent.CombatService)
local DoomService = require(script.Parent.DoomService)
local Costumes = require(game:GetService("ServerScriptService").Modules.Costumes)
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

-- With StreamingEnabled a far teleport can land before the area is loaded: ask the client to stream it in first (yields briefly).
local function streamTo(p: Player, pos: Vector3)
	pcall(function() p:RequestStreamAroundAsync(pos, 4) end)
end

-- Lobby character (waiting / dead players): NOT a combatant, no kit (Role "Lobby" enables no input context).
local function toLobby(p: Player)
	p:SetAttribute("Role", "Lobby")
	local pos = MapPoint("LobbySpawn", Config.Lobby.Spawn)
	streamTo(p, pos)
	p:LoadCharacter()
	local ch = p.Character
	if ch then ch:PivotTo(CFrame.new(pos)) end
end
RoundService.toLobby = toLobby

-- A dead body that must outlive the player's next character (the conversion drone works on it): detach it from the player
-- (LoadCharacter destroys the CURRENT character only), park it in workspace.Corpses, remove it once the conversion is over.
local corpses = Instance.new("Folder")
corpses.Name = "Corpses"
corpses.Parent = workspace
local function keepCorpse(p: Player, ch: Model)
	p.Character = nil
	ch.Parent = corpses
	task.spawn(function()
		while ch.Parent and p.Parent and p:GetAttribute("ConvertAt") ~= nil do task.wait(0.5) end
		task.wait(Config.Lobby.CorpseLinger)
		if ch.Parent then ch:Destroy() end
	end)
end

-- Spawns the player's character for their current role and registers it with the combat/kit services.
local function spawnPlayer(p: Player)
	task.spawn(function()
		local role = p:GetAttribute("Role")
		if phase == "Lobby" or role == nil or role == "Lobby" then toLobby(p) return end
		streamTo(p, if role == "Doom" then MapPoint("DoomSpawn", R.DoomSpawn) else MapPoint("SurvivorSpawn", R.SurvivorSpawn))
		p:LoadCharacter()
		local ch = p.Character
		if not ch then return end
		if role == "Doom" then
			ch:ScaleTo(Config.Doom.Scale) -- placeholder: Doom is big
			ch:PivotTo(CFrame.new(MapPoint("DoomSpawn", R.DoomSpawn) + Vector3.new(0, 3 * (Config.Doom.Scale - 1), 0))) -- bigger legs: root higher
			Costumes.apply(ch, "Doom")
			CombatService.register(ch, Config.Doom.Hp, "Doom", Config.Doom.WalkSpeed)
			DoomService.onSpawn(ch)
		else
			ch:PivotTo(CFrame.new(MapPoint("SurvivorSpawn", R.SurvivorSpawn)))
			CombatService.register(ch, Config.Soldier.Hp, "Survivor", Config.Soldier.WalkSpeed)
			SoldierService.refill(ch)
			HeroService.equip(p) -- picked hero (if any) replaces the plain Soldier registration
		end
	end)
end

-- Who becomes Doom: EconomyService installs the GDD priority draw (saved priority, new-player boost); until then (or if it
-- fails) random, never the same player twice in a row.
local doomPicker: (({ Player }) -> Player?)? = nil
function RoundService.setDoomPicker(fn: ({ Player }) -> Player?) doomPicker = fn end

local function assignRoles()
	local list = Players:GetPlayers()
	local doom: Player? = nil
	if #list >= 2 or workspace:GetAttribute("Tutorial") then -- the tutorial's lone player is Doom (GDD 18)
		local ok, picked = if doomPicker then pcall(doomPicker, list) else false, nil
		if ok and picked then
			doom = picked
		else
			local pool = table.clone(list)
			local i = lastDoom and table.find(pool, lastDoom)
			if i then table.remove(pool, i) end
			doom = pool[math.random(1, #pool)]
		end
		lastDoom = doom
	end
	for _, p in list do p:SetAttribute("Role", if p == doom then "Doom" else "Soldier") end
end

local function enter(newPhase: string)
	phase, elapsed = newPhase, 0
	local dur = if newPhase == "Lobby" then R.LobbySeconds elseif newPhase == "Prep" then R.PrepSeconds elseif newPhase == "Combat" then R.CombatSeconds
		elseif newPhase == "Resolution" then R.ConclusionSeconds elseif newPhase == "Rewards" then R.RewardsSeconds else 0
	workspace:SetAttribute("Phase", newPhase)
	replica:Set({ "state" }, newPhase)
	replica:Set({ "timerDuration" }, dur)
	replica:Set({ "startTime" }, workspace:GetServerTimeNow())
	DoombotService.setActive(false) -- wave bots are not part of the GDD design

	if newPhase == "Lobby" then
		VoxelService.reset()
		corpses:ClearAllChildren()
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

-- Kill feed entry for everyone: display names (hero name added), teams for the colours. Killer "" = no credited killer.
local function feedName(x: any): (string, string)
	if typeof(x) ~= "Instance" then return "", "" end
	local p = if x:IsA("Player") then x else Players:GetPlayerFromCharacter(x)
	local ch = if x:IsA("Player") then x.Character else x
	local name = if p then p.DisplayName else x.Name
	local hero = ch and ch:GetAttribute("Hero")
	local def = if typeof(hero) == "string" then (Config.Heroes :: any)[hero] else nil
	if def then name ..= ` ({def.Name})` end
	return name, ((ch and ch:GetAttribute("Team")) or "") :: string
end

function RoundService.Start()
	CombatService.onDied(function(model: Model, source: any)
		local kn, kt = feedName(source)
		local vn, vt = feedName(model)
		if source == model or (typeof(source) == "Instance" and source:IsA("Player") and source.Character == model) then kn, kt = "", "" end
		NetWorkEvents.Round.Feed:FireAllClients(kn, kt, vn, vt)
	end)
	game:GetService("StarterPlayer").EnableMouseLockOption = false -- the default shift lock sits on Shift (sprint/run/dash); ShiftLock.luau is the Alt version
	Players.CharacterAutoLoads = false -- we decide when characters (re)spawn: none during Combat
	replica:Replicate()
	local function track(p: Player)
		p.CharacterAdded:Connect(function(ch)
			local hum = ch:WaitForChild("Humanoid") :: Humanoid
			hum.Died:Connect(function()
				if phase == "Prep" then -- practice deaths before the fight: back to the spawn
					task.delay(R.RespawnDelay, function() if p.Parent then spawnPlayer(p) end end)
				else -- Combat / Resolution / Rewards / Lobby: watch the body for a moment, then wait in the lobby (Doombot conversion spawns from there)
					task.delay(Config.Lobby.DeathCam, function()
						if not p.Parent or p.Character ~= ch then return end -- already respawned (conversion, new phase)
						keepCorpse(p, ch)
						toLobby(p)
					end)
				end
			end)
		end)
		if phase == "Prep" then p:SetAttribute("Role", "Soldier") end -- late joiner is a Soldier, not a role-less fighter
		if phase ~= "Combat" then spawnPlayer(p) else -- joiners during Combat enter as Doombots: wait in the lobby until a slot is free
			task.spawn(function()
				toLobby(p) -- first, so the conversion's LoadCharacter always comes after it
				require(script.Parent.ConversionService).convertNow(p)
			end)
		end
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
