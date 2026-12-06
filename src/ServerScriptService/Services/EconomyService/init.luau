--!strict
-- Shared currency, saved stats, hero unlocks and Doom selection priority (GDD 13, 15, 20). Server-only math: every payout comes
-- from server events, never a client claim; purchases are checked here (price, ownership, balance) and logged.
-- Data: Shared/PlayerData (DataServiceTyped / ProfileStore). Payouts: Shared/Payouts. Doom draw: Shared/DoomQueue.
-- shortcut: Doom survival bonuses (GDD undefined), Doombot X-ray assists, battle pass XP and the hero-queue boost are not wired.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local Payouts = require(ReplicatedStorage.Modules.Shared.Payouts)
local DoomQueue = require(ReplicatedStorage.Modules.Shared.DoomQueue)
local PlayerData = require(ReplicatedStorage.Modules.Shared.PlayerData)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local CombatService = require(script.Parent.CombatService)
local MedicalService = require(script.Parent.MedicalService)
local RoundService = require(script.Parent.RoundService)
local HeroService = require(script.Parent.HeroService)
local DoombotKitService = require(script.Parent.DoombotKitService)

local E = Config.Economy
local data = PlayerData.server
local EconomyService = {}

local carried: { [Player]: number } = {} -- damage to Doom not yet worth a whole Cash
local participants: { [Player]: boolean } = {} -- in the round when Combat started (or joined during it)
local doomPlayer: Player? = nil
local wasBot: { [Player]: boolean } = {} -- became a Doombot during this round's Combat (daily quest)

local function asPlayer(source: any): Player?
	if typeof(source) ~= "Instance" then return nil end
	if source:IsA("Player") then return source end
	if source:IsA("Model") then return Players:GetPlayerFromCharacter(source) end
	return nil
end

function EconomyService.pay(p: Player, amount: number)
	local d = data[p]
	if not d or amount <= 0 then return end
	d.Cash(function(v: number) return v + amount end)
	p:SetAttribute("RoundEarned", ((p:GetAttribute("RoundEarned") :: number?) or 0) + amount) -- this round's earnings (Rewards screen)
end

local function stat(p: Player, key: string, n: number)
	local d = data[p]
	if not d then return end
	local s = (d.Stats :: any)[key]
	s(function(v: number?) return (v or 0) + n end)
end

-- ---- daily: trial tickets (GDD 19) + quests (GDD 21), reset at midnight UTC -----------------------------------------

local function today(): number return os.time() // 86400 end

-- The player's data with Daily reset if the UTC day changed; publishes TrialsLeft for the HUD.
local function daily(p: Player): any
	local d = data[p]
	if not d then return nil end
	if d.Daily.Day() ~= today() then
		d.Daily.Day(today()); d.Daily.Trials(E.TrialsPerDay); d.Daily.Progress({})
	end
	p:SetAttribute("TrialsLeft", d.Daily.Trials())
	return d
end

local function quest(p: Player, id: string, n: number)
	local d = daily(p)
	if not d then return end
	for _, q in E.Quests do
		if q.Id ~= id then continue end
		local streak, streakDay, day = d.Daily.Streak(), d.Daily.StreakDay(), today()
		local v, pay = Payouts.quest(d.Daily.Progress[id]() or 0, n, q.Goal, q.Reward, Payouts.streakMult(streak, streakDay, day))
		d.Daily.Progress[id](v)
		if pay == 0 then return end
		EconomyService.pay(p, pay)
		for _, other in E.Quests do if (d.Daily.Progress[other.Id]() or 0) < other.Goal then return end end
		d.Daily.Streak(Payouts.nextStreak(streak, streakDay, day)); d.Daily.StreakDay(day) -- every quest done today
		return
	end
end

-- ---- first-time experience flag (TutorialService) ---------------------------------------------------------------

-- Yields until the player's data loaded. True for a brand-new account (never finished the tutorial, never played a round).
function EconomyService.needsTutorial(p: Player): boolean
	data.Service:waitForData(p)
	local d = data[p]
	return d ~= nil and not d.TutorialDone() and d.Stats.Rounds() == 0
end

function EconomyService.finishTutorial(p: Player)
	local d = data[p]
	if d then d.TutorialDone(true) end
end

-- ---- hero shop ----------------------------------------------------------------------------------------------------

function EconomyService.owns(p: Player, hero: string): boolean
	local d = data[p]
	return d ~= nil and (d.OwnedHeroes() :: any)[hero] == true
end

-- Returns true when bought. Server-side checks only: known hero with a price, not owned yet, enough Cash.
function EconomyService.buyHero(p: Player, hero: string): boolean
	local def = (Config.Heroes :: any)[hero]
	local price = def and def.Unlock
	local d = data[p]
	if not (d and typeof(price) == "number") or EconomyService.owns(p, hero) or d.Cash() < price then return false end
	d.Cash(function(v: number) return v - price end)
	d.OwnedHeroes[hero](true)
	print(`[Economy] {p.Name} ({p.UserId}) bought {hero} for {price}, Cash left {d.Cash()}`) -- audit log (GDD 26)
	return true
end

-- ---- Doom selection priority ----------------------------------------------------------------------------------------

local function entries(list: { Player }): { { key: Player, weight: number } }
	local out = {}
	for _, p in list do
		local d = data[p]
		local prio = if d then d.DoomPriority() else 0
		local rounds = if d then d.Stats.Rounds() else 0
		table.insert(out, { key = p, weight = DoomQueue.weight(prio, rounds) })
	end
	return out
end

-- Each player's current Doom chance (player attribute DoomChance, %), shown in the lobby.
local function publishChances()
	local list = Players:GetPlayers()
	local chances = DoomQueue.chances(entries(list))
	for _, p in list do p:SetAttribute("DoomChance", if #list >= 2 then math.floor(chances[p] + 0.5) else nil) end
end

function EconomyService.Start()
	-- payouts
	CombatService.onDamaged(function(model: Model, dealt: number, source: any)
		local p = asPlayer(source)
		if not p then return end
		local team = model:GetAttribute("Team")
		if team == "Doom" and p:GetAttribute("Role") ~= "Doom" then
			local cash, left = Payouts.fromDamage(carried[p] or 0, dealt, E.DamagePerCash)
			carried[p] = left
			EconomyService.pay(p, cash)
			stat(p, "DamageToDoom", math.floor(dealt + 0.5))
			quest(p, "DamageDoom", dealt)
		elseif team == "Survivor" and p:GetAttribute("Role") == "Doombot" then
			EconomyService.pay(p, E.BotHit) -- Small Beam hit
			if MedicalService.isChanneling(model) then EconomyService.pay(p, E.BotInterrupt) end -- the hit breaks a heal / revive
		end
	end)
	CombatService.onDied(function(model: Model, source: any)
		local p = asPlayer(source)
		if not p or Players:GetPlayerFromCharacter(model) == p then return end
		stat(p, "Kills", 1)
		if p:GetAttribute("Role") == "Doom" and model:GetAttribute("Team") == "Survivor" then
			EconomyService.pay(p, Payouts.doomKill(E, model:GetAttribute("Hero") ~= nil))
		end
	end)
	MedicalService.onRevive(function(reviver: Model)
		local p = Players:GetPlayerFromCharacter(reviver)
		if not p then return end
		EconomyService.pay(p, E.Revive)
		stat(p, "Revives", 1)
		quest(p, "Revives", 1)
	end)
	DoombotKitService.onRepaired(function(bot: Model)
		local p = Players:GetPlayerFromCharacter(bot)
		if p then EconomyService.pay(p, E.BotRepair) end
	end)

	-- hero shop + ownership-gated picks; a locked hero is pickable while the player has a trial ticket (spent at Combat start)
	HeroService.setOwnership(function(p: Player, hero: string): boolean
		if EconomyService.owns(p, hero) then return true end
		local d = daily(p)
		return d ~= nil and d.Daily.Trials() > 0
	end)
	NetWorkEvents.Shop.BuyHero.OnServerEvent:Connect(function(p: Player, hero: string)
		if typeof(hero) == "string" then EconomyService.buyHero(p, hero) end
	end)

	-- Doom draw by priority
	RoundService.setDoomPicker(function(list: { Player }): Player?
		return DoomQueue.pick(entries(list), math.random())
	end)

	-- who played this round: everyone present when Combat starts, plus anyone who joins during it
	workspace:GetAttributeChangedSignal("Phase"):Connect(function()
		local phase = workspace:GetAttribute("Phase")
		if phase == "Lobby" then publishChances() end
		if phase ~= "Combat" then return end
		table.clear(participants); table.clear(carried); table.clear(wasBot)
		doomPlayer = nil
		for _, p in Players:GetPlayers() do
			participants[p] = true
			p:SetAttribute("RoundEarned", 0)
			if p:GetAttribute("Role") == "Doom" then doomPlayer = p end
			local hero = p:GetAttribute("HeroPick")
			local d = daily(p)
			if d and typeof(hero) == "string" and p:GetAttribute("Role") ~= "Doom" and not EconomyService.owns(p, hero) then
				d.Daily.Trials(function(v: number) return math.max(0, v - 1) end) -- the trial round starts: spend the ticket
				p:SetAttribute("TrialsLeft", d.Daily.Trials())
				print(`[Economy] {p.Name} ({p.UserId}) trial {hero}, {d.Daily.Trials()} left today`)
			end
		end
	end)
	local function track(p: Player)
		p:GetAttributeChangedSignal("Role"):Connect(function()
			if p:GetAttribute("Role") == "Doombot" and workspace:GetAttribute("Phase") == "Combat" then wasBot[p] = true end
		end)
	end
	for _, p in Players:GetPlayers() do track(p); task.spawn(function() data.Service:waitForData(p); daily(p) end) end
	Players.PlayerAdded:Connect(function(p)
		track(p)
		if workspace:GetAttribute("Phase") == "Combat" then participants[p] = true end
		task.spawn(function() data.Service:waitForData(p); daily(p); publishChances() end)
	end)
	Players.PlayerRemoving:Connect(function(p) participants[p] = nil; carried[p] = nil; wasBot[p] = nil; task.defer(publishChances) end)
	RoundService.onRoundEnded(function(winner: string)
		for p in participants do
			if not p.Parent then continue end
			local isDoom = p == doomPlayer
			p:SetAttribute("RoundResult", `{winner}{if isDoom then " (Doom)" else ""}`)
			stat(p, "Rounds", 1)
			if isDoom then stat(p, "DoomRounds", 1) end
			local d = data[p]
			if d then d.DoomPriority(function(v: number) return if isDoom then 0 else v + 1 end) end -- GDD 13: priority resets when chosen
			local bonus = Payouts.roundEnd(E, winner, isDoom)
			if bonus > 0 then
				stat(p, "Wins", 1)
				EconomyService.pay(p, bonus)
			end
			quest(p, "Rounds", 1)
			if wasBot[p] then quest(p, "DoombotRound", 1) end
			if winner == "Survivors" and not isDoom then quest(p, "SurvivorWin", 1) end
			if isDoom and winner ~= "Survivors" then quest(p, "DoomSurvive", 1) end -- Doom was not defeated
		end
	end)
end

return EconomyService
