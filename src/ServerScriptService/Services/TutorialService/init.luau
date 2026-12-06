--!strict
-- GDD 18 first-time experience: a brand-new account is sent to its own reserved server and plays ONE Doom-first match
-- against AI Soldier waves that it cannot lose (God), with timed input prompts (client: TutorialPrompts). The win pays
-- the normal Doom payouts (first currency), sets TutorialDone, and teleports the player to a public server.
-- Studio cannot teleport: admin "tutorial" runs it on the current server instead.
-- shortcut: the bots are the plain AI Soldiers (no cover / revive / flee from GDD 18); upgrade with an FTUE bot brain.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local RoundService = require(script.Parent.RoundService)
local BotService = require(script.Parent.BotService)
local CombatService = require(script.Parent.CombatService)
local EconomyService = require(script.Parent.EconomyService)

local T = Config.Tutorial
local TutorialService = {}
local active = false
local wavesLeft = 0

-- This server is a reserved one (no owner) and the player arrived with the tutorial flag.
local function arrivedForTutorial(p: Player): boolean
	if game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0 then return false end
	local data = p:GetJoinData().TeleportData
	return typeof(data) == "table" and (data :: any).Tutorial == true
end

local function teleport(p: Player, options: TeleportOptions?)
	local ok, err = pcall(function() TeleportService:TeleportAsync(game.PlaceId, { p }, options) end)
	if not ok then warn(`[Tutorial] teleport failed for {p.Name}: {err}`) end -- the player just keeps playing here
end

-- This server becomes the tutorial: no lobby or role select, the lone player is Doom (RoundService.assignRoles).
function TutorialService.run()
	if active then return end
	if RoundService.getPhase() ~= "Lobby" then RoundService.force("Lobby") end -- roles are only assigned when Prep starts (Studio: mid-round)
	active, wavesLeft = true, T.Waves -- after the Lobby reset: entering Lobby ends a tutorial
	workspace:SetAttribute("Tutorial", true)
	RoundService.force("Combat")
end

function TutorialService.Start()
	Players.PlayerAdded:Connect(function(p)
		if arrivedForTutorial(p) then TutorialService.run(); return end
		if RunService:IsStudio() or game.PrivateServerId ~= "" then return end
		task.spawn(function()
			if not EconomyService.needsTutorial(p) or not p.Parent then return end
			local options = Instance.new("TeleportOptions")
			options.ShouldReserveServer = true
			options:SetTeleportData({ Tutorial = true })
			teleport(p, options)
		end)
	end)
	RoundService.onRoundEnded(function()
		if not active then return end
		for _, p in Players:GetPlayers() do
			EconomyService.finishTutorial(p)
			if not RunService:IsStudio() then task.delay(Config.Round.ConclusionSeconds, teleport, p) end -- to a public server
		end
	end)
	workspace:GetAttributeChangedSignal("Phase"):Connect(function()
		if active and workspace:GetAttribute("Phase") == "Lobby" then -- Studio run finished: back to normal rounds
			active = false
			workspace:SetAttribute("Tutorial", nil)
		end
	end)
end

function TutorialService.Tick(_, _dt: number)
	if not active or workspace:GetAttribute("Phase") ~= "Combat" then return end
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		if ch and p:GetAttribute("Role") == "Doom" and not ch:GetAttribute("God") then ch:SetAttribute("God", true) end -- cannot lose
	end
	-- next wave while one bot is still up, so the round does not end between waves
	if wavesLeft > 0 and CombatService.count("Survivor", true) <= (if wavesLeft == T.Waves then 0 else 1) then
		wavesLeft -= 1
		BotService.spawnSoldiers(T.Wave)
	end
end

return TutorialService
