--!strict
-- Iron Man (GDD 7). Passive Flight (double-tap jump, fuel gauge; the client flies, see HeroController/Flight; no voxel destruction).
-- M1 palm laser (2 shots/s, hold to repeat). 1 Core Laser (2.5 s channel toward the aim: pierces bots, x2 against the Energy Shield),
-- 2 Micro Missiles (homing salvo at up to 4 targets, Doom first; with no lock they fly straight and burst where they land),
-- 3 Repulsor Dash (instant-speed dash), U Hulkbuster (separate Armor, bleed/limb immune, a whole different kit: see IronBuster.luau). Numbers: Config.Heroes.Iron.
-- shortcut: flight is client-driven (like Doom's); the server only meters fuel, so a cheater could ignore the ceiling. Upgrade: altitude check in tick.
-- Hit checks: spherecast (blasters), box overlap along a wall-clipped ray (laser, punch), sphere overlap (missile targets).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local CombatService = require(script.Parent.Parent.CombatService)
local DoomService = require(script.Parent.Parent.DoomService)
local VoxelService = require(script.Parent.Parent.VoxelService)
local IronBuster = require(script.Parent.IronBuster)

local I = Config.Heroes.Iron
local Iron = {}
local RED, GOLD = Color3.fromRGB(255, 80, 60), Color3.fromRGB(255, 200, 80)

local function serverNow(): number return workspace:GetServerTimeNow() end
local function busterOn(st: any): boolean return st.busterEnd ~= nil end
local function shielded(m: Model): boolean return ((m:GetAttribute("Shield") :: number?) or 0) > 0 end

local function wallParams(): RaycastParams? -- only the castle blocks beams; characters are pierced
	local v = workspace:FindFirstChild("Voxels")
	if not v then return nil end
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { v }
	return rp
end

-- Length of a beam from origin along dir before it meets the castle.
local function beamLength(origin: Vector3, dir: Vector3, range: number): number
	local rp = wallParams()
	local hit = if rp then EasyCast:rayCast(origin, dir * range, { params = rp }) else nil
	return if hit then hit.Distance else range
end

function Iron.onEquip(ctx)
	local st = ctx.st
	st.fuel, st.lastFuel, st.flying, st.nextShot, st.laserEnd, st.laserNext, st.busterEnd = I.Flight.Fuel, 0, false, 0, nil, 0, nil
	st.gen = (st.gen or 0) + 1
	IronBuster.leave(ctx)
	ctx.ch:SetAttribute("Fuel", st.fuel)
	for _, a in { "Flying", "BusterUntil", "LaserUntil" } do ctx.ch:SetAttribute(a, nil) end
end

local function setFlying(ctx, on: boolean)
	local st = ctx.st
	if on and (st.fuel < 5 or st.laserEnd) then on = false end
	st.flying = on
	ctx.ch:SetAttribute("Flying", if on then true else nil)
end

-- M1: one palm shot (hitscan). Fires at nothing too.
function Iron.m1(ctx, aim: Vector3)
	if busterOn(ctx.st) then return IronBuster.m1(ctx, aim) end
	if ctx.st.laserEnd or ctx.onCd("M") then return end
	ctx.startCd("M", I.Palm.Cooldown)
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local hit = EasyCast:sphereCast(origin, I.Palm.Radius, aim * I.Palm.Range, { params = ctx.excluding() })
	ctx.trail(origin, if hit then hit.Position else origin + aim * I.Palm.Range, GOLD)
	local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if m and ctx.enemy(m) then
		CombatService.damage(m, I.Palm.Damage, ctx.player or ctx.ch)
		ctx.hitMark()
	end
end

local function laser(ctx)
	local st = ctx.st
	if st.laserEnd or ctx.onCd("1") then return end
	ctx.startCd("1", I.Laser.Cooldown)
	setFlying(ctx, false)
	st.laserEnd, st.laserNext = os.clock() + I.Laser.Seconds, 0
	ctx.ch:SetAttribute("LaserUntil", serverNow() + I.Laser.Seconds)
	CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed * I.Laser.MoveMult)
end

local function laserTick(ctx)
	local st = ctx.st
	st.laserNext = os.clock() + I.Laser.Tick
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local dir = st.aim
	local len = beamLength(origin, dir, I.Laser.Range)
	ctx.trail(origin, origin + dir * len, RED)
	local cf = CFrame.lookAt(origin, origin + dir) * CFrame.new(0, 0, -len / 2)
	for _, m in EasyCast.modelsOf(EasyCast:overlapBox(cf, Vector3.new(I.Laser.Width, I.Laser.Width, len), { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		CombatService.damage(m, I.Laser.Damage * (if shielded(m) then I.Laser.ShieldMult else 1), ctx.player or ctx.ch)
		ctx.hitMark()
	end
end

local function missiles(ctx, aim: Vector3)
	if ctx.onCd("2") or busterOn(ctx.st) then return end
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local rp = wallParams()
	local targets: { Model } = {}
	for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(origin, I.Missiles.Range, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		local to = m:GetPivot().Position - origin
		local clear = not rp or not EasyCast:rayCast(origin, to, { params = rp }) -- lock needs a clear line
		if to.Unit:Dot(aim) > 0.3 and clear then table.insert(targets, m) end
	end
	table.sort(targets, function(a, b) -- Doom first, then nearest
		local da, db = CombatService.getTeam(a) == "Doom", CombatService.getTeam(b) == "Doom"
		if da ~= db then return da end
		return (a:GetPivot().Position - origin).Magnitude < (b:GetPivot().Position - origin).Magnitude
	end)
	ctx.startCd("2", I.Missiles.Cooldown)
	local gen = ctx.st.gen
	local free: Vector3? = nil -- no lock: the aim point (wall hit or the end of the range), each missile fanned out a little
	if #targets == 0 then
		local hit = EasyCast:rayCast(origin, aim * I.Missiles.Range, { params = ctx.excluding() })
		free = if hit then hit.Position else origin + aim * I.Missiles.Range
	end
	for i = 1, I.Missiles.Count do
		local target: Model? = if #targets > 0 then targets[(i - 1) % math.min(#targets, I.Missiles.Targets) + 1] else nil
		task.delay((i - 1) * I.Missiles.Interval, function()
			if ctx.st.gen ~= gen or (target and not CombatService.isAlive(target)) then return end
			local from = ctx.root.Position + Vector3.new(0, 1.5, 0)
			local fan = if free then CFrame.lookAt(origin, free).RightVector * ((i - (I.Missiles.Count + 1) / 2) * I.Missiles.Spread) else Vector3.zero
			local to = if target then target:GetPivot().Position else (free :: Vector3) + fan
			local p = Instance.new("Part")
			p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Material, p.Color = Vector3.new(0.4, 0.4, 1.4), true, false, false, false, Enum.Material.Neon, GOLD
			p.CFrame = CFrame.lookAt(from, to)
			p:SetAttribute("Fx", "Missile")
			p.Parent = workspace
			local secs = math.max((to - from).Magnitude / I.Missiles.Speed, 0.05)
			TweenService:Create(p, TweenInfo.new(secs, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(to, to + (to - from)) }):Play()
			Debris:AddItem(p, secs)
			task.delay(secs, function() -- every missile ends in a small explosion: damage to everything close, and it breaks walls
				if ctx.st.gen ~= gen then return end
				local boom = Instance.new("Explosion") -- visual only
				boom.Position, boom.BlastRadius, boom.BlastPressure, boom.DestroyJointRadiusPercent = to, I.Missiles.Splash, 0, 0
				boom.Visible = false; boom:SetAttribute("Fx", "Boom"); boom:SetAttribute("FxColor", Color3.fromRGB(255, 170, 70)) -- cartoon blast (Vfx)
				boom.Parent = workspace
				VoxelService.damageSphere(to, I.Missiles.Carve, I.Missiles.CarveDamage, ctx.ch)
				local hitSet: { [Model]: boolean } = {}
				if target and CombatService.isAlive(target) then hitSet[target] = true end -- the lock always takes the hit
				for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(to, I.Missiles.Splash, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do hitSet[m] = true end
				for m in hitSet do
					CombatService.damage(m, I.Missiles.Damage, ctx.player or ctx.ch)
					CombatService.launch(m, to, Config.Launch.Explosion)
					ctx.hitMark()
				end
			end)
		end)
	end
end

local function ult(ctx)
	if ((ctx.ch:GetAttribute("UltCharge") :: number?) or 0) < 100 or ctx.onCd("U") then return end
	ctx.ch:SetAttribute("UltCharge", 0)
	ctx.startCd("U", I.Buster.Seconds)
	ctx.st.busterEnd = os.clock() + I.Buster.Seconds
	ctx.ch:SetAttribute("BusterUntil", serverNow() + I.Buster.Seconds)
	CombatService.setShield(ctx.ch, I.Buster.Armor)
	if ctx.st.laserEnd then ctx.st.laserEnd = nil; ctx.ch:SetAttribute("LaserUntil", nil); CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed) end
	IronBuster.enter(ctx)
end

function Iron.use(ctx, slot: string, aim: Vector3, hold: boolean)
	if slot == "F" then if hold then setFlying(ctx, not ctx.st.flying) end
	elseif not hold then return
	elseif busterOn(ctx.st) and slot ~= "U" then IronBuster.use(ctx, slot, aim) -- the Hulkbuster has its own kit
	elseif slot == "1" then laser(ctx)
	elseif slot == "2" then missiles(ctx, aim)
	elseif slot == "3" then
		if ctx.onCd("3") then return end
		ctx.startCd("3", I.Dash.Cooldown)
		ctx.dash(I.Dash.Speed, I.Dash.Seconds) -- instant top speed, quick brake (Mover "dash")
	elseif slot == "U" then ult(ctx) end
end

function Iron.tick(ctx, dt: number)
	local st = ctx.st
	local t = os.clock()
	-- fuel: drains while flying, refills on the ground after a delay
	if st.flying then
		st.fuel = math.max(0, st.fuel - I.Flight.Drain * dt)
		st.lastFuel = t
		if st.fuel <= 0 or CombatService.isDowned(ctx.ch) then setFlying(ctx, false) end
	elseif t - st.lastFuel >= I.Flight.RegenDelay and ctx.root.AssemblyLinearVelocity.Y > -1 then
		st.fuel = math.min(I.Flight.Fuel, st.fuel + I.Flight.Regen * dt)
	end
	if math.abs(((ctx.ch:GetAttribute("Fuel") :: number?) or -1) - st.fuel) > 0.5 then ctx.ch:SetAttribute("Fuel", st.fuel) end

	if st.laserEnd then
		if t >= st.laserEnd then
			st.laserEnd = nil
			ctx.ch:SetAttribute("LaserUntil", nil)
			CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed)
		elseif t >= st.laserNext then laserTick(ctx) end
	end
	if st.busterEnd then
		local armorGone = ((ctx.ch:GetAttribute("Shield") :: number?) or 0) <= 0 and t > st.busterEnd - I.Buster.Seconds + 1
		if t >= st.busterEnd or armorGone then -- ends on the timer or when the armor is shot off: the suit is thrown and explodes
			st.busterEnd = nil
			ctx.ch:SetAttribute("BusterUntil", nil)
			CombatService.setShield(ctx.ch, 0)
			IronBuster.exit(ctx)
		else
			CombatService.medkit(ctx.ch, 0) -- Hulkbuster: no bleed, no limb injury
			IronBuster.tick(ctx, dt)
		end
	end
end

return Iron
