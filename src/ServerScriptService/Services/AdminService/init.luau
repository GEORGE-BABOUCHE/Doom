--!strict
-- Dev/admin commands for solo testing. STUDIO ONLY: the handler is never connected in a live server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local BotService = require(script.Parent.BotService)
local CombatService = require(script.Parent.CombatService)
local DoomService = require(script.Parent.DoomService)
local RoundService = require(script.Parent.RoundService)
local SoldierService = require(script.Parent.SoldierService)
local VoxelService = require(script.Parent.VoxelService)
local HeroService = require(script.Parent.HeroService)

local AdminService = {}
local fastOriginal: { [string]: number }? = nil

local function char(p: Player): Model? return p.Character end
local PHASES = { Lobby = true, Prep = true, Combat = true, Resolution = true, Rewards = true }

local commands: { [string]: (Player, string) -> () } = {
	phase = function(_, a) if PHASES[a] then RoundService.force(a) end end,
	win = function(_, a) if a == "Doom" or a == "Survivors" or a == "Draw" then RoundService.finish(a) end end,
	fast = function() -- toggle short rounds
		local r = Config.Round :: any
		if fastOriginal then
			r.PrepSeconds, r.CombatSeconds, r.ConclusionSeconds, r.RewardsSeconds = fastOriginal.p, fastOriginal.c, fastOriginal.x, fastOriginal.r
			fastOriginal = nil
		else
			fastOriginal = { p = r.PrepSeconds, c = r.CombatSeconds, x = r.ConclusionSeconds, r = r.RewardsSeconds }
			r.PrepSeconds, r.CombatSeconds, r.ConclusionSeconds, r.RewardsSeconds = 3, 120, 3, 2
		end
	end,
	noend = function() workspace:SetAttribute("DebugNoEnd", if workspace:GetAttribute("DebugNoEnd") then nil else true) end, -- toggle: round cannot end
	role = function(p, a) if a == "Doom" or a == "Soldier" then RoundService.setRole(p, a) end end,
	heal = function(p) local c = char(p); if c then CombatService.reset(c) end end,
	hp = function(p, a) local c, n = char(p), tonumber(a); if c and n then CombatService.setHp(c, n) end end,
	hero = function(p, a) HeroService.pick(p, if a == "" then nil else a, true) end, -- Captain|Spider|Hulk|Thor|Iron, empty clears
	revive = function(p) local c = char(p); if c then CombatService.revive(c, Config.Medical.ReviveHp) end end,
	kill = function(p) local c = char(p); if c then CombatService.damage(c, 1e6, "Admin") end end,
	god = function(p) local c = char(p); if c then c:SetAttribute("God", if c:GetAttribute("God") then nil else true) end end,
	bleed = function(p, a) local c = char(p); if c then CombatService.damage(c, 1, "Admin", { bleed = a }) end end, -- a = Light|Moderate|Severe
	injure = function(p, a) local c = char(p); if c then CombatService.damage(c, 1, "Admin", { injury = a }) end end, -- a = Arm|Leg
	treat = function(p) local c = char(p); if c then CombatService.treat(c, "All") end end,
	ammo = function(p) local c = char(p); if c and c:GetAttribute("Team") == "Survivor" then SoldierService.refill(c) end end,
	ai = function(_, a) BotService.spawnSoldiers(tonumber(a) or Config.Bots.SoldierCount) end,
	dummy = function(_, a) -- optional arg "x,y,z"
		local x, y, z = string.match(a, "^(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)$")
		BotService.spawnDummyDoom(if x then Vector3.new(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number) else nil)
	end,
	clearbots = function() BotService.clear() end,
	voxels = function() VoxelService.reset() end,
	hitboxes = function() workspace:SetAttribute("DebugHits", if workspace:GetAttribute("DebugHits") then nil else true) end, -- toggle: draw every ray / hitbox (EasyCast)
	cooldowns = function() DoomService.resetCooldowns() end, -- also fills fuel and Overload
	tp = function(p, a)
		local c = char(p)
		local pos = ({ survivor = Config.Round.SurvivorSpawn, doom = Config.Round.DoomSpawn, center = Vector3.new(0, 5, -80) })[a]
		if c and pos then c:PivotTo(CFrame.new(pos)) end
	end,
}

function AdminService.Start()
	if not RunService:IsStudio() then return end
	NetWorkEvents.Debug.Admin.OnServerEvent:Connect(function(player: Player, cmd: string, arg: string)
		local fn = commands[cmd]
		if fn then
			local ok, err = pcall(fn, player, arg)
			if not ok then warn("[Admin]", cmd, arg, err) end
		end
	end)
end

return AdminService
