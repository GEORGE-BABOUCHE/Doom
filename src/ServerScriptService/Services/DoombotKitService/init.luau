--!strict
-- Doombot kit (GDD 10, scaled-down boss toolkit): a small gun (hitscan shots with a short cooldown), a short dash, X-ray, Healing.
-- Hover (a 1-3 stud float above the floor) is client movement (DoombotController). Server-authoritative here: the client sends
-- "Shoot"/"Dash"/"XRay"/"Heal"/"HealStop" + aim; cooldowns, range, damage and healing live here.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local AntiCheat = require(script.Parent.AntiCheatService)
local CombatService = require(script.Parent.CombatService)

local K = Config.Doombot
local DoombotKitService = {}
type St = { cd: { [string]: number }, healTarget: Model?, healStart: number, healed: number }
local states: { [Model]: St } = {}
local repairedHandlers: { (Model) -> () } = {}
-- (bot) when a repair channel runs to its end (payouts)
function DoombotKitService.onRepaired(fn: (Model) -> ()) table.insert(repairedHandlers, fn) end

local function now(): number return os.clock() end
local function st(m: Model): St
	local s = states[m]
	if not s then
		s = { cd = {}, healTarget = nil, healStart = 0, healed = 0 }
		states[m] = s
		m.Destroying:Once(function() states[m] = nil end)
	end
	return s
end

local function botOf(p: Player): (Model?, BasePart?, St?)
	local ch = p.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (ch and root) or p:GetAttribute("Role") ~= "Doombot" or workspace:GetAttribute("Phase") ~= "Combat" then return nil end
	if not CombatService.isAlive(ch) or CombatService.getTeam(ch) ~= "Bot" or CombatService.isRagdolled(ch) then return nil end
	return ch, root, st(ch)
end

local function startCd(m: Model, s: St, id: string, secs: number)
	s.cd[id] = now() + secs
	m:SetAttribute("Cd" .. id, workspace:GetServerTimeNow() + secs)
end
local function onCd(s: St, id: string): boolean return now() < (s.cd[id] or 0) end

-- Gun: one hitscan shot per Gun.Cooldown (the client just keeps asking while the button is held). Chip damage, no voxel damage;
-- real damage interrupts heals/revives on its own (MedicalService looks at CombatService.lastHit).
local function shoot(p: Player, aim: Vector3)
	local ch, root, s = botOf(p)
	if not (ch and root and s) or onCd(s, "Gun") then return end
	s.cd.Gun = now() + K.Gun.Cooldown
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { ch }
	local hit = EasyCast:rayCast(origin, aim * K.Gun.Range, { params = params })
	local to = if hit then hit.Position else origin + aim * K.Gun.Range
	local tracer = Instance.new("Part") -- a brief green tracer (Doom's colour) so everyone sees the shot
	local len = (to - origin).Magnitude
	tracer.Anchored, tracer.CanCollide, tracer.CanQuery, tracer.CanTouch, tracer.CastShadow = true, false, false, false, false
	tracer.Material, tracer.Color, tracer.Size = Enum.Material.Neon, Color3.fromRGB(90, 255, 130), Vector3.new(0.12, 0.12, len)
	tracer.CFrame = CFrame.lookAt(origin, to) * CFrame.new(0, 0, -len / 2)
	tracer.Parent = workspace
	Debris:AddItem(tracer, 0.06)
	local v = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while v and v.Parent and v.Parent:IsA("Model") do v = v.Parent end
	if v and CombatService.getTeam(v) == "Survivor" and CombatService.isAlive(v) then
		CombatService.damage(v, K.Gun.Damage, p)
		p:SetAttribute("HitSeq", ((p:GetAttribute("HitSeq") :: number?) or 0) + 1)
	end
end

-- Dash: the server owns the cooldown and bumps DashSeq; the owning client applies the burst (it owns the character's physics).
local function dash(p: Player)
	local ch, _, s = botOf(p)
	if not (ch and s) or onCd(s, "Dash") then return end
	startCd(ch, s, "Dash", K.Dash.Cooldown)
	ch:SetAttribute("DashSeq", ((ch:GetAttribute("DashSeq") :: number?) or 0) + 1)
end

-- X-ray: pings survivors for Doom (the Doom client highlights them while XRayUntil is in the future).
local function xray(p: Player)
	local ch, _, s = botOf(p)
	if not (ch and s) or onCd(s, "XRay") then return end
	startCd(ch, s, "XRay", K.XRay.Cooldown)
	for _, d in CollectionService:GetTagged("DoomUnit") do d:SetAttribute("XRayUntil", workspace:GetServerTimeNow() + K.XRay.Seconds) end
end

local function healers(target: Model): number
	local n = 0
	for _, s in states do if s.healTarget == target then n += 1 end end
	return n
end

-- Missing Energy Shield on a target whose shield is up (Doom): the Heal repairs that first (GDD: 15 Shield/s or 10 HP/s).
local function shieldGap(m: Model): number
	local s = CombatService.getState(m)
	if not s or not m:GetAttribute("ShieldOn") then return 0 end
	return math.max(s.shieldMax - s.shield, 0)
end

local function full(m: Model): boolean
	local s = CombatService.getState(m)
	return s == nil or (s.hp >= s.maxHp and shieldGap(m) <= 0)
end

-- Heal: repairs Doom if he is within range (max MaxOnDoom bots at once), otherwise the bot itself. Refused (no cooldown) when the
-- target is already at full health, and it stops by itself the moment it gets there.
local function heal(p: Player)
	local ch, root, s = botOf(p)
	if not (ch and root and s) or onCd(s, "Heal") or s.healTarget then return end
	local target = ch
	for _, d in CombatService.inRadius("Doom", root.Position, K.Heal.Range) do
		if healers(d) < K.Heal.MaxOnDoom then target = d; break end
	end
	if full(target) then return end
	s.healTarget, s.healStart, s.healed = target, now(), 0
	ch:SetAttribute("HealProgress", 0)
end

local function stopHeal(m: Model, s: St)
	if not s.healTarget then return end
	s.healTarget = nil
	m:SetAttribute("HealProgress", nil)
	if s.healed > 0 then startCd(m, s, "Heal", K.Heal.Cooldown) end -- no cooldown if nothing was healed
end

function DoombotKitService.Start()
	NetWorkEvents.Doombot.Use.OnServerEvent:Connect(function(p: Player, id: string, aim: Vector3)
		if not AntiCheat.validDirection(aim) then return end
		if id == "Shoot" then shoot(p, aim) elseif id == "Dash" then dash(p) elseif id == "XRay" then xray(p) elseif id == "Heal" then heal(p)
		elseif id == "HealStop" then local ch, _, s = botOf(p); if ch and s then stopHeal(ch, s) end end
	end)
end

function DoombotKitService.Tick(_, dt: number)
	for m, s in states do
		local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local target = s.healTarget
		if not target then continue end
		if not root or not CombatService.isAlive(m) then
			stopHeal(m, s)
			continue
		end
		-- Healing channel: interrupted by any damage or by the target leaving range; ends after Seconds or at full health.
		local tr = target:FindFirstChild("HumanoidRootPart") :: BasePart?
		local near = target == m or (tr ~= nil and (tr.Position - root.Position).Magnitude <= K.Heal.Range * 1.5)
		local t = now()
		if not CombatService.isAlive(target) or not near or CombatService.lastHit(m) > s.healStart or full(target) then
			stopHeal(m, s)
		else
			if shieldGap(target) > 0 then
				local st = CombatService.getState(target) :: any
				local add = math.min(K.Heal.ShieldPerSec * dt, shieldGap(target))
				CombatService.setShield(target, st.shield + add)
				s.healed += add
			else
				local before = CombatService.getHp(target) or 0
				CombatService.heal(target, K.Heal.HpPerSec * dt)
				s.healed += (CombatService.getHp(target) or 0) - before
			end
			local prog = (t - s.healStart) / K.Heal.Seconds
			m:SetAttribute("HealProgress", math.min(prog, 1))
			if prog >= 1 then
				for _, fn in repairedHandlers do task.spawn(fn, m) end
				stopHeal(m, s)
			end
		end
	end
end

return DoombotKitService
