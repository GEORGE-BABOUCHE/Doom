--!strict
-- Channels: revive a downed teammate (4 s) and self-heal with a Medkit (3.5 s) or Bandage (2 s). The client only says
-- "holding X" / "released"; the server validates uses, range and time every frame. Any real damage (not bleed) interrupts a
-- channel. Dead players cannot be revived.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local CombatService = require(script.Parent.CombatService)
local HeroService = require(script.Parent.HeroService)

local M = Config.Medical
local MedicalService = {}
local reviveHandlers: { (Model, Model) -> () } = {}
-- (reviver, revived) when a revive channel completes (payouts, stats)
function MedicalService.onRevive(fn: (Model, Model) -> ()) table.insert(reviveHandlers, fn) end
-- kind: "Revive" | "Medkit" | "Bandage"; target = the downed teammate for Revive
type Channel = { kind: string, target: Model?, t: number, secs: number, startedAt: number }
local channels: { [Model]: Channel } = {}
function MedicalService.isChanneling(m: Model): boolean return channels[m] ~= nil end -- a hit now breaks the channel (Doombot payout)
local USES = { Medkit = "Medkits", Bandage = "Bandages" } -- attribute holding the uses left

local function cancel(m: Model)
	if channels[m] then
		channels[m] = nil
		m:SetAttribute("ReviveProgress", nil)
		m:SetAttribute("HealProgress", nil)
	end
end

local function canAct(m: Model): boolean
	return m:GetAttribute("Hero") == nil and CombatService.getTeam(m) == "Survivor" and CombatService.isAlive(m) and not CombatService.isDowned(m) and not m:GetAttribute("ChainHp")
end

-- Full kit for a (re)spawned soldier (called from SoldierService.refill).
function MedicalService.refill(m: Model)
	cancel(m)
	m:SetAttribute("Medkits", M.Medkit.Uses)
	m:SetAttribute("Bandages", M.Bandage.Uses)
end

local function needs(m: Model, kind: string): boolean
	local s = CombatService.getState(m)
	if not s then return false end
	if kind == "Medkit" then return s.hp < s.maxHp or s.bleed ~= nil or s.arm or s.leg end
	return s.bleed == "Light" or s.bleed == "Moderate" -- a bandage cannot stop Severe
end

local function start(player: Player, kind: string)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (ch and root) or channels[ch] or not canAct(ch) then return end
	if kind == "Revive" then
		local best, bestD = nil, math.huge
		for _, v in CombatService.inRadius("Survivor", root.Position, M.ReviveRange) do
			local d = (v:GetPivot().Position - root.Position).Magnitude
			if v ~= ch and CombatService.isDowned(v) and d < bestD then best, bestD = v, d end
		end
		if best then channels[ch] = { kind = kind, target = best, t = 0, secs = M.ReviveSeconds * HeroService.auraMult(ch, "ReviveMult"), startedAt = os.clock() } end
	elseif USES[kind] and ((ch:GetAttribute(USES[kind]) :: number?) or 0) > 0 and needs(ch, kind) then
		channels[ch] = { kind = kind, t = 0, secs = (M :: any)[kind].Seconds, startedAt = os.clock() }
	end
end

function MedicalService.Start()
	NetWorkEvents.Medical.Use.OnServerEvent:Connect(function(player: Player, kind: string, hold: boolean)
		if kind ~= "Revive" and not USES[kind] then return end
		if hold then start(player, kind) elseif player.Character then cancel(player.Character) end
	end)
	Players.PlayerRemoving:Connect(function(p) if p.Character then cancel(p.Character) end end)
end

local function finish(m: Model, c: Channel)
	if c.kind == "Revive" then
		if CombatService.revive(c.target :: Model, M.ReviveHp) then for _, fn in reviveHandlers do task.spawn(fn, m, c.target :: Model) end end
	elseif c.kind == "Medkit" then
		CombatService.medkit(m, M.Medkit.Heal)
	else
		CombatService.treat(m, "Light") -- stops Light and Moderate
	end
	if USES[c.kind] then m:SetAttribute(USES[c.kind], ((m:GetAttribute(USES[c.kind]) :: number?) or 1) - 1) end
end

function MedicalService.Tick(_, dt: number)
	for m, c in channels do
		local ok = canAct(m) and CombatService.lastHit(m) <= c.startedAt
		if ok and c.kind == "Revive" then
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			ok = root ~= nil and CombatService.isDowned(c.target)
			if ok and root then
				ok = false
				for _, v in CombatService.inRadius("Survivor", root.Position, M.ReviveRange) do if v == c.target then ok = true end end
			end
		elseif ok then
			ok = needs(m, c.kind)
		end
		if not ok then cancel(m); continue end -- out of range, state changed, no longer needed, or hit
		c.t += dt
		m:SetAttribute(if c.kind == "Revive" then "ReviveProgress" else "HealProgress", c.t / c.secs)
		if c.t >= c.secs then
			finish(m, c)
			cancel(m)
		end
	end
end

return MedicalService
