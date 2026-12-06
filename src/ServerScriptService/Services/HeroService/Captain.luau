--!strict
-- Captain America (GDD 7). His weapon is his shield: NO rifle or grenades (Config.Heroes.Captain.NoRifle).
-- Passive aura: nearby Soldiers reload/revive faster and bleed less (HeroService.auraMult, non-stacking).
-- 1 Vibranium Block (2 s of frontal absorption, then a cooldown), 2 Shield Throw (the shield flies out, ricochets and RETURNS:
-- until it is back he cannot block, throw or bash), 3 Shield Bash (lunge + interrupt), 4 Avengers Rally (armor + stops
-- Light/Moderate bleed), U Peak Conditioning (speed/damage surge). Numbers: Config.Heroes.Captain (placeholders).
-- Hit checks: spherecast (throw), box overlap (bash), sphere overlap (ricochet target search, rally).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local CombatService = require(script.Parent.Parent.CombatService)
local DoomService = require(script.Parent.Parent.DoomService)
local Melee = require(script.Parent.Melee)

local C = Config.Heroes.Captain
local Captain = {}

local function serverNow(): number return workspace:GetServerTimeNow() end
local function dmgMult(st: any): number return if st.peakEnd and os.clock() < st.peakEnd then C.Peak.DamageMult else 1 end

function Captain.onEquip(ctx)
	local st = ctx.st
	st.blocking, st.blockEnd, st.peakEnd, st.shieldAway = false, 0, nil, false
	st.gen = (st.gen or 0) + 1
	for _, a in { "Blocking", "ShieldAway", "PeakUntil" } do ctx.ch:SetAttribute(a, nil) end
end

local function shieldOk(ctx): boolean return not ctx.st.shieldAway end

-- Incoming damage: while the shield is raised, everything from the front (Laser and punches included) is absorbed.
function Captain.modifier(model: Model, st: any, _amount: number, src: Model?): number
	if st.blocking and src then
		local to = src:GetPivot().Position - model:GetPivot().Position
		local fwd = model:GetPivot().LookVector
		if to.Magnitude > 0.1 and fwd:Dot(Vector3.new(to.X, 0, to.Z).Unit) >= math.cos(math.rad(C.Block.ArcDeg / 2)) then return 0 end
	end
	return if (model:GetAttribute("RallyUntil") or 0) > serverNow() then C.Rally.DamageMult else 1
end

local function speedNow(ctx): number
	local st = ctx.st
	return Config.Soldier.WalkSpeed * (if st.blocking then C.Block.SpeedMult else 1) * (if st.peakEnd and os.clock() < st.peakEnd then C.Peak.SpeedMult else 1)
end

-- Block lasts Block.Seconds (release early to drop it); the cooldown starts when it ENDS, however it ended.
local function setBlock(ctx, on: boolean)
	local st = ctx.st
	if on == st.blocking then return end
	if on then
		if ctx.onCd("1") or not shieldOk(ctx) then return end
		st.blockEnd = os.clock() + C.Block.Seconds
	else
		ctx.startCd("1", C.Block.Cooldown)
	end
	st.blocking = on
	ctx.ch:SetAttribute("Blocking", if on then true else nil)
	ctx.ch:SetAttribute("BlockUntil", if on then serverNow() + C.Block.Seconds else nil) -- the HUD counts down from this
	CombatService.setBaseSpeed(ctx.ch, speedNow(ctx))
end

-- Shield Throw: the path is fixed at the throw (spherecast to the first enemy, then nearest unhit enemies within range), but each
-- hit lands when the flying shield ARRIVES (distance / Throw.Speed) and the shield only returns after the last leg back to Captain.
local function throw(ctx, aim: Vector3)
	local st = ctx.st
	if st.shieldAway or st.blocking or ctx.onCd("2") then return end
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local hit = EasyCast:sphereCast(origin, C.Throw.Radius, aim * C.Throw.Range, { params = ctx.excluding() })
	local first = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	local points: { Vector3 } = { origin }
	local targets: { Model } = {}
	if first and ctx.enemy(first) then
		local hitSet: { [Model]: boolean } = {}
		local target = first :: Model
		for _ = 0, C.Throw.Ricochets do
			hitSet[target] = true
			table.insert(targets, target)
			local tp = target:GetPivot().Position
			table.insert(points, tp)
			local nextT, nextD = nil, C.Throw.RicochetRange
			for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(tp, C.Throw.RicochetRange), function(m) return ctx.enemy(m) and not hitSet[m] end) do
				local d = (m:GetPivot().Position - tp).Magnitude
				if d < nextD then nextT, nextD = m, d end
			end
			if not nextT then break end
			target = nextT
		end
	else
		table.insert(points, origin + aim * (if hit then hit.Distance else C.Throw.Range)) -- missed: flies out and comes back
	end
	table.insert(points, origin) -- back to Captain
	st.shieldAway = true
	ctx.ch:SetAttribute("ShieldAway", true)
	if st.blocking then setBlock(ctx, false) end

	-- the flying shield (a neon disc moved leg by leg) and the timed hits
	local disc = Instance.new("Part")
	disc.Shape, disc.Size, disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch = Enum.PartType.Cylinder, Vector3.new(0.3, 2.4, 2.4), true, false, false, false
	disc.Material, disc.Color, disc.CFrame = Enum.Material.Neon, Color3.fromRGB(120, 170, 255), CFrame.new(origin) * CFrame.Angles(0, 0, math.rad(90))
	disc:SetAttribute("Fx", "CapShield") -- clients draw the modelled shield + a trail on it (Vfx)
	disc.Parent = workspace
	local gen, t = st.gen, 0
	for i = 2, #points do
		local leg = (points[i] - points[i - 1]).Magnitude
		local dur = math.max(leg / C.Throw.Speed, 0.03)
		local toCaptain = i == #points
		local idx = i - 1 -- targets[idx] is the one this leg ends at (none for the last, return leg)
		local at = t
		task.delay(at, function()
			TweenService:Create(disc, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = CFrame.new(if toCaptain and ctx.root.Parent then ctx.root.Position + Vector3.new(0, 1.5, 0) else points[i]) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
		end)
		t += dur
		local target = targets[idx]
		if target and not toCaptain then
			task.delay(t, function()
				if st.gen ~= gen or not CombatService.isAlive(target) then return end
				local dmg = (if idx == 1 then C.Throw.Damage else C.Throw.RicochetDamage) * dmgMult(st)
				if CombatService.getTeam(target) == "Bot" and (CombatService.getHp(target) or 0) <= C.Throw.WeakBotHp then
					CombatService.damage(target, 1e6, ctx.player or ctx.ch) -- weak Doombots are destroyed outright
				else
					CombatService.damage(target, dmg, ctx.player or ctx.ch)
				end
				if CombatService.getTeam(target) == "Doom" then CombatService.stagger(target, C.Throw.StaggerSeconds) end
				ctx.hitMark()
				for _, v in CombatService.inRadius("Survivor", target:GetPivot().Position, 15) do -- "snapping Arcane Chains"
					if v:GetAttribute("ChainHp") then v:SetAttribute("ChainHp", 0) end
				end
			end)
		end
	end
	task.delay(t, function() -- the shield is back
		disc:Destroy()
		if st.gen ~= gen then return end
		st.shieldAway = false
		ctx.ch:SetAttribute("ShieldAway", nil)
		ctx.startCd("2", C.Throw.Cooldown)
	end)
end

-- Shield Bash: the client lunges (LungeSeq), the server hits a box ahead: damage, stagger, and it cancels Doom's Laser.
local function bash(ctx, aim: Vector3)
	if ctx.onCd("3") or not shieldOk(ctx) or ctx.st.blocking then return end
	ctx.startCd("3", C.Bash.Cooldown)
	local flat = Vector3.new(aim.X, 0, aim.Z)
	if flat.Magnitude < 1e-3 then flat = ctx.root.CFrame.LookVector end
	ctx.burst(flat.Unit * C.Bash.Lunge, 0.15)
	local cf = CFrame.lookAt(ctx.root.Position, ctx.root.Position + flat) * CFrame.new(0, 0, -C.Bash.Range / 2)
	local params = EasyCast.overlapParams(nil, { ctx.ch })
	for _, m in EasyCast.modelsOf(EasyCast:overlapBox(cf, Vector3.new(C.Bash.Width, 6, C.Bash.Range), { overlap = params }), ctx.enemy) do
		CombatService.damage(m, C.Bash.Damage * dmgMult(ctx.st), ctx.player or ctx.ch)
		if CombatService.getTeam(m) == "Doom" then
			if DoomService.interrupt(m) then CombatService.stagger(m, C.Bash.StaggerSeconds) end
		end
		ctx.hitMark()
	end
end

-- Avengers Rally: allies in range get armor (damage mult, non-stacking) and Light+Moderate bleed stops for Seconds.
local function rally(ctx)
	if ctx.onCd("4") then return end
	ctx.startCd("4", C.Rally.Cooldown)
	for _, m in CombatService.inRadius("Survivor", ctx.root.Position, C.Rally.Range) do
		m:SetAttribute("RallyUntil", serverNow() + C.Rally.Seconds)
		CombatService.treat(m, "Light")
	end
end

local function ult(ctx)
	if ((ctx.ch:GetAttribute("UltCharge") :: number?) or 0) < 100 or ctx.onCd("U") then return end
	ctx.ch:SetAttribute("UltCharge", 0)
	ctx.startCd("U", C.Peak.Seconds)
	ctx.st.peakEnd = os.clock() + C.Peak.Seconds
	ctx.ch:SetAttribute("PeakUntil", serverNow() + C.Peak.Seconds)
	CombatService.setBaseSpeed(ctx.ch, speedNow(ctx))
	for _, m in CombatService.inRadius("Survivor", ctx.root.Position, C.Rally.Range) do -- smaller buff for nearby Soldiers
		if m ~= ctx.ch then
			CombatService.setBaseSpeed(m, Config.Soldier.WalkSpeed * C.Peak.AllySpeedMult)
			task.delay(C.Peak.Seconds, function() if CombatService.isAlive(m) then CombatService.setBaseSpeed(m, Config.Soldier.WalkSpeed) end end)
		end
	end
end

-- M1: shield strikes (a combo of box swings); not while blocking or while the shield is away.
function Captain.m1(ctx, aim: Vector3)
	if ctx.st.blocking or not shieldOk(ctx) then return end
	Melee.swing(ctx, C.Melee, aim, dmgMult(ctx.st))
end

function Captain.use(ctx, slot: string, aim: Vector3, hold: boolean)
	if slot == "1" then setBlock(ctx, hold)
	elseif not hold then return
	elseif slot == "2" then throw(ctx, aim) elseif slot == "3" then bash(ctx, aim) elseif slot == "4" then rally(ctx) elseif slot == "U" then ult(ctx) end
end

function Captain.tick(ctx, _dt: number)
	local st = ctx.st
	if st.blocking and os.clock() >= st.blockEnd then setBlock(ctx, false) end -- the 2 s are up
	if (ctx.ch:GetAttribute("RallyUntil") or 0) > serverNow() or (st.peakEnd and os.clock() < st.peakEnd) then CombatService.treat(ctx.ch, "Light") end
	if st.peakEnd and os.clock() >= st.peakEnd then
		st.peakEnd = nil
		CombatService.setBaseSpeed(ctx.ch, speedNow(ctx))
	end
	for _, m in CombatService.inRadius("Survivor", ctx.root.Position, C.Rally.Range) do -- allies under Rally keep bleeding stopped
		if (m:GetAttribute("RallyUntil") or 0) > serverNow() then CombatService.treat(m, "Light") end
	end
end

return Captain
