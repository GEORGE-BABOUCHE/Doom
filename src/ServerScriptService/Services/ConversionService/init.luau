--!strict
-- Doombot conversion (GDD 10): an eliminated PLAYER keeps playing as a weak robot for Doom. 8 s after elimination the player
-- spawns as a Doombot (hatch spawn, 50 HP, "Bot" team, Role "Doombot"); a destroyed Doombot rebuilds after 12 s; at most
-- Config.Doombot.Cap bots at once (the spawn waits). Mid-round joiners enter at once. If the player leaves while converting or
-- playing a Doombot, an AI Doombot (DoombotService brain) takes the slot.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local CombatService = require(script.Parent.CombatService)
local Costumes = require(game:GetService("ServerScriptService").Modules.Costumes)
local DoombotService = require(script.Parent.DoombotService)

local C = Config.Doombot
local ConversionService = {}
local pending: { [Player]: boolean } = {} -- a spawn is already scheduled for this player

local function inCombat(): boolean return workspace:GetAttribute("Phase") == "Combat" end

local function spawnBot(p: Player)
	local at = DoombotService.hatch()
	pcall(function() p:RequestStreamAroundAsync(at, 4) end) -- coming from the far lobby: stream the hatch area in first
	p:SetAttribute("Role", "Doombot")
	p:LoadCharacter()
	local ch = p.Character
	if not ch then return end
	ch:PivotTo(CFrame.new(at))
	Costumes.apply(ch, "Doombot", p:GetAttribute("HeroPick") :: string?) -- robot look; a converted hero keeps a colour band
	-- GDD: a converted hero keeps a visual trait and 65 HP (not the hero's abilities); everyone else is a Standard 50 HP Doombot
	CombatService.register(ch, if p:GetAttribute("HeroPick") then C.ConvertedHp else C.Hp, "Bot", C.WalkSpeed)
	CollectionService:AddTag(ch, "BotUnit")
end

-- Schedules the spawn after `delay` seconds; retries every second while the cap is full. Safe to call twice.
local function schedule(p: Player, delay: number)
	if pending[p] then return end
	pending[p] = true
	p:SetAttribute("ConvertAt", workspace:GetServerTimeNow() + delay)
	task.spawn(function()
		task.wait(delay)
		while p.Parent and inCombat() and CombatService.count("Bot", true) >= C.Cap do task.wait(1) end -- cap: wait for a free slot
		pending[p] = nil
		p:SetAttribute("ConvertAt", nil)
		if p.Parent and inCombat() then spawnBot(p) end
	end)
end

-- Joiners during Combat skip the countdown (GDD: "enter immediately as Standard Doombots").
function ConversionService.convertNow(p: Player) schedule(p, 0) end

function ConversionService.Start()
	CombatService.onDied(function(model: Model)
		local p = Players:GetPlayerFromCharacter(model)
		if not p or not inCombat() then return end
		local team = model:GetAttribute("Team")
		if team == "Survivor" then schedule(p, C.Convert) elseif team == "Bot" and p:GetAttribute("Role") == "Doombot" then schedule(p, C.Rebuild) end
	end)
	Players.PlayerRemoving:Connect(function(p)
		local ch = p.Character
		local wasBot = p:GetAttribute("Role") == "Doombot" and ch ~= nil and CombatService.isAlive(ch)
		if inCombat() and (pending[p] or wasBot) then DoombotService.summon(1) end -- AI fallback keeps the slot
		pending[p] = nil
	end)
end

return ConversionService
