--!strict
-- Thor (GDD 7). Passive static charge (ability hits stack; full = bonus vs Doom's Energy Shield + arcs to nearby bots).
-- 1 Mjolnir Throw (flies its whole range through anything, carving and hitting each enemy once; press again to recall it, it hits on the way
-- back; it auto-recalls), 2 Hammer Flight (0.4 s spin, then a continuous client-side thrust toward the camera, shockwave on impact), 3 Lightning Strike (telegraphed vertical bolt), 4 Storm Aura (speed,
-- hurts close bots, resists Light bleed), U Bifrost Slam (big delayed bolt: shatters the Shield, damage, stagger).
-- Mjolnir rule: while the hammer is thrown (HammerAway) everything that needs it is refused: M1, Hammer Flight, Lightning Strike, Bifrost.
-- Hit checks: spherecast (hammer), ray (target points), sphere overlap (bolts, shockwave). Numbers: Config.Heroes.Thor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local CombatService = require(script.Parent.Parent.CombatService)
local DoomService = require(script.Parent.Parent.DoomService)
local VoxelService = require(script.Parent.Parent.VoxelService)
local Melee = require(script.Parent.Melee)
local Sweep = require(script.Parent.Sweep)

local T = Config.Heroes.Thor
local Thor = {}
local BLUE = Color3.fromRGB(120, 190, 255)

local function serverNow(): number return workspace:GetServerTimeNow() end
local function speedNow(st: any): number return Config.Soldier.WalkSpeed * (if st.stormEnd then T.Storm.SpeedMult else 1) end

local function shatter(m: Model) -- strips the Energy Shield (the overflow of a hit never reaches HP, so remove it in its own hit)
	local sh = m:GetAttribute("Shield")
	if typeof(sh) == "number" and sh > 0 then CombatService.damage(m, sh, nil) end
end

-- One ability hit on an enemy. A full charge: x ShieldMult against a shielded Doom, and the hit arcs to bots near the target.
local function strike(ctx, target: Model, dmg: number)
	local st = ctx.st
	local full = (st.charge or 0) >= T.Charge.Max
	local shielded = (target:GetAttribute("Shield") :: number? or 0) > 0
	CombatService.damage(target, dmg * (if full and shielded then T.Charge.ShieldMult else 1), ctx.player or ctx.ch)
	ctx.hitMark()
	if full then
		st.charge = 0
		for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(target:GetPivot().Position, T.Charge.ArcRadius), function(m) return m ~= target and ctx.enemy(m) and CombatService.getTeam(m) == "Bot" end) do
			CombatService.damage(m, T.Charge.ArcDamage, ctx.player or ctx.ch)
			ctx.trail(target:GetPivot().Position, m:GetPivot().Position, BLUE)
		end
	else
		st.charge = (st.charge or 0) + 1
	end
	ctx.ch:SetAttribute("Charge", st.charge)
end

local function hasHammer(ctx): boolean return ctx.st.hammer == nil end

-- Where a bolt lands: the aim ray's hit, or the end of the range dropped onto the ground below it (so it works at nothing / in the air).
local function boltPoint(ctx, aim: Vector3, range: number): Vector3
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local hit = EasyCast:rayCast(origin, aim * range, { params = ctx.excluding() })
	if hit then return hit.Position end
	local tip = origin + aim * range
	local down = EasyCast:rayCast(tip, Vector3.new(0, -200, 0), { params = ctx.excluding() })
	return if down then down.Position else tip
end

local function snapChains(ctx, around: Vector3)
	for _, v in CombatService.inRadius("Survivor", around, 15) do
		if v:GetAttribute("ChainHp") then v:SetAttribute("ChainHp", 0) end
	end
end

function Thor.onEquip(ctx)
	local st = ctx.st
	st.charge, st.hammer, st.flyAt, st.flyEnd, st.stormEnd, st.stormNext = 0, nil, nil, nil, nil, 0
	st.gen = (st.gen or 0) + 1
	ctx.ch:SetAttribute("Charge", 0)
	for _, a in { "HammerAway", "StormUntil" } do ctx.ch:SetAttribute(a, nil) end
end

local function disc(origin: Vector3): Part
	local p = Instance.new("Part")
	p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Material, p.Color, p.Position = Vector3.new(1.4, 1.4, 2.4), true, false, false, false, Enum.Material.Metal, Color3.fromRGB(150, 150, 160), origin
	p:SetAttribute("Fx", "ThorHammer") -- clients draw the modelled hammer + lightning trail on it (Vfx)
	p.Parent = workspace
	return p
end

-- A vertical bolt after a telegraph ring: fn(point) lands at the end of `delay`.
local function bolt(ctx, point: Vector3, radius: number, delay: number, fn: (Vector3) -> ())
	local ring = Instance.new("Part")
	ring.Shape, ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = Enum.PartType.Cylinder, true, false, false, false
	ring.Material, ring.Color, ring.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 220, 90), 0.5
	ring.Size, ring.CFrame = Vector3.new(0.3, radius * 2, radius * 2), CFrame.new(point + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	local gen = ctx.st.gen
	task.delay(delay, function()
		ring:Destroy()
		if ctx.st.gen ~= gen then return end
		local b = Instance.new("Part")
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.Material, b.Color = true, false, false, false, Enum.Material.Neon, BLUE
		b.Size, b.CFrame = Vector3.new(radius * 0.5, 120, radius * 0.5), CFrame.new(point + Vector3.new(0, 60, 0))
		b:SetAttribute("Fx", "Bolt")
		b.Parent = workspace
		TweenService:Create(b, TweenInfo.new(0.25), { Transparency = 1 }):Play()
		Debris:AddItem(b, 0.3)
		fn(point)
	end)
end

-- Mjolnir flies its WHOLE range whatever it meets (no stop on hit): Sweep carves voxels and hits each enemy once as it passes.
local function throw(ctx, aim: Vector3)
	local st = ctx.st
	local gen = st.gen
	local function alive() return st.gen == gen end
	local function pass(from: Vector3, to: Vector3, dmg: number, speed: number, done: () -> ())
		local seen: { [Model]: boolean } = {}
		Sweep.run(from, to, speed, T.Throw.Step, alive, function(p: Vector3)
			VoxelService.damageSphere(p, T.Throw.Carve, T.Throw.CarveDamage, ctx.ch)
			for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(p, T.Throw.Radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
				if not seen[m] then seen[m] = true; strike(ctx, m, dmg) end
			end
			snapChains(ctx, p)
		end)
		task.delay((to - from).Magnitude / speed + 0.02, function() if alive() then done() end end)
	end
	if st.hammer == "out" then -- recall: it flies back to Thor through everything in between
		st.hammer = "back"
		local from = st.hammerAt :: Vector3
		local to = ctx.root.Position + Vector3.new(0, 1.5, 0)
		local p = st.hammerPart :: Part
		-- the recall is FAST: RecallSeconds for the full range (scaled down for a shorter throw)
		local secs = math.max(T.Throw.RecallSeconds * (to - from).Magnitude / T.Throw.Range, 0.15)
		TweenService:Create(p, TweenInfo.new(secs, Enum.EasingStyle.Linear), { Position = to }):Play()
		pass(from, to, T.Throw.RecallDamage, (to - from).Magnitude / secs, function()
			p:Destroy(); st.hammer = nil; ctx.ch:SetAttribute("HammerAway", nil); ctx.startCd("1", T.Throw.Cooldown)
		end)
		return
	end
	if st.hammer or ctx.onCd("1") then return end
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local landing = origin + aim * T.Throw.Range
	local p = disc(origin)
	st.hammer, st.hammerPart, st.hammerAt, st.hammerOut = "flying", p, landing, os.clock()
	ctx.ch:SetAttribute("HammerAway", true)
	local secs = math.max((landing - origin).Magnitude / T.Throw.Speed, 0.05)
	TweenService:Create(p, TweenInfo.new(secs, Enum.EasingStyle.Linear), { Position = landing, Orientation = Vector3.new(0, 0, 720) }):Play()
	pass(origin, landing, T.Throw.Damage, T.Throw.Speed, function() if st.hammer == "flying" then st.hammer, st.hammerOut = "out", os.clock() end end)
end

local function flight(ctx, aim: Vector3)
	local st = ctx.st
	if not hasHammer(ctx) or st.flyEnd or ctx.onCd("2") then return end
	ctx.startCd("2", T.Flight.Cooldown)
	local gen = st.gen
	st.flyAt, st.flyEnd = os.clock() + T.Flight.Spin, os.clock() + T.Flight.Spin + T.Flight.Seconds
	task.delay(T.Flight.Spin, function() -- the spin, then the launch
		if st.gen ~= gen then return end
		ctx.fly(T.Flight.Speed, T.Flight.Seconds) -- steerable thrust toward the camera with a launch surge (Mover "fly")
	end)
end

local function impact(ctx)
	local st = ctx.st
	st.flyAt, st.flyEnd = nil, nil
	ctx.stopMove()
	local pos = ctx.root.Position
	VoxelService.damageSphere(pos, T.Flight.CarveRadius, T.Flight.CarveDamage, ctx.ch)
	for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(pos, T.Flight.Radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		strike(ctx, m, T.Flight.Damage)
	end
end

local function lightning(ctx, aim: Vector3)
	if ctx.onCd("3") or not hasHammer(ctx) then return end
	ctx.startCd("3", T.Strike.Cooldown)
	bolt(ctx, boltPoint(ctx, aim, T.Strike.Range), T.Strike.Radius, T.Strike.Delay, function(p)
		VoxelService.damageSphere(p, T.Strike.Radius, T.Strike.CarveDamage, ctx.ch)
		for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(p, T.Strike.Radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do strike(ctx, m, T.Strike.Damage) end
	end)
end

local function storm(ctx)
	if ctx.onCd("4") then return end
	ctx.startCd("4", T.Storm.Cooldown)
	ctx.st.stormEnd, ctx.st.stormNext = os.clock() + T.Storm.Seconds, 0
	ctx.ch:SetAttribute("StormUntil", serverNow() + T.Storm.Seconds)
	CombatService.setBaseSpeed(ctx.ch, speedNow(ctx.st))
end

local function bifrost(ctx, aim: Vector3)
	if ((ctx.ch:GetAttribute("UltCharge") :: number?) or 0) < 100 or ctx.onCd("U") or not hasHammer(ctx) then return end
	local at = boltPoint(ctx, aim, T.Bifrost.Range)
	ctx.ch:SetAttribute("UltCharge", 0)
	ctx.startCd("U", T.Bifrost.Delay)
	bolt(ctx, at, T.Bifrost.Radius, T.Bifrost.Delay, function(p)
		VoxelService.damageSphere(p, T.Bifrost.Radius, T.Bifrost.CarveDamage, ctx.ch)
		for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(p, T.Bifrost.Radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
			if CombatService.getTeam(m) == "Doom" then
				shatter(m)
				DoomService.interrupt(m)
				CombatService.stagger(m, T.Bifrost.StaggerSeconds)
			end
			CombatService.damage(m, T.Bifrost.Damage, ctx.player or ctx.ch)
			if CombatService.getTeam(m) == "Bot" then CombatService.launch(m, p, Config.Launch.Bifrost) end
			ctx.hitMark()
		end
	end)
end

-- M1: Mjolnir swings; they break the wall in front of him too.
function Thor.m1(ctx, aim: Vector3)
	if not hasHammer(ctx) then return end
	local hits = Melee.swing(ctx, T.Melee, aim, nil, function(m, dmg) strike(ctx, m, dmg) end)
	if not hits then return end
	local flat = Vector3.new(aim.X, 0, aim.Z)
	flat = if flat.Magnitude < 1e-3 then ctx.root.CFrame.LookVector else flat.Unit
	VoxelService.damageSphere(ctx.root.Position + flat * (T.Melee.Range * 0.6) + Vector3.new(0, 1.5, 0), T.Melee.Carve, T.Melee.CarveDamage, ctx.ch)
end

function Thor.use(ctx, slot: string, aim: Vector3, hold: boolean)
	if not hold then return end
	if slot == "1" then throw(ctx, aim) elseif slot == "2" then flight(ctx, aim) elseif slot == "3" then lightning(ctx, aim)
	elseif slot == "4" then storm(ctx) elseif slot == "U" then bifrost(ctx, aim) end
end

function Thor.tick(ctx, _dt: number)
	local st = ctx.st
	if st.hammer == "out" and os.clock() - st.hammerOut >= T.Throw.AutoRecall then throw(ctx, Vector3.zAxis) end
	if st.flyEnd and os.clock() >= (st.flyAt :: number) then
		local moving = ctx.root.AssemblyLinearVelocity.Magnitude
		st.flyPeak = math.max(st.flyPeak or 0, moving)
		-- timed out, or it was going fast and stopped dead against something
		if os.clock() >= st.flyEnd or (st.flyPeak > T.Flight.Speed * 0.4 and moving < st.flyPeak * 0.3) then st.flyPeak = nil; impact(ctx) end
	end
	if st.stormEnd then
		if os.clock() >= st.stormEnd then
			st.stormEnd = nil
			ctx.ch:SetAttribute("StormUntil", nil)
			CombatService.setBaseSpeed(ctx.ch, speedNow(st))
		else
			CombatService.treat(ctx.ch, "Light")
			if os.clock() >= st.stormNext then
				st.stormNext = os.clock() + T.Storm.Tick
				for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(ctx.root.Position, T.Storm.Range), function(m) return ctx.enemy(m) and CombatService.getTeam(m) == "Bot" end) do
					CombatService.damage(m, T.Storm.Damage, ctx.player or ctx.ch)
				end
			end
		end
	end
end

return Thor
