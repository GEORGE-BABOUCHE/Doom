--!strict
-- Hulk (GDD 7). Passive Rage (meter: damage, regen, always immune to Light+Moderate bleed).
-- M1 punches (break voxels). 1 Hulk Smash (ground shockwave: damage, breaks voxels, flattens weak bots, slows Doom), 2 Gamma Leap
-- (HOLD to charge, jump on RELEASE, lands with a shockwave that scales with the charge),
-- 3 Thunderclap (box: damage, interrupts + staggers Doom, pushes bots, snaps nearby chains), 4 Boulder Throw (a flying rock that
-- breaks voxels on impact), U Worldbreaker (40% damage reduction, bleed/limb immune, Smash/Thunderclap stagger + carve more).
-- Hit checks: sphere overlap (smash), box overlap (clap), spherecast (boulder). Numbers: Config.Heroes.Hulk.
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

local H = Config.Heroes.Hulk
local Hulk = {}

local function serverNow(): number return workspace:GetServerTimeNow() end
local function worldOn(st: any): boolean return st.worldEnd ~= nil and os.clock() < st.worldEnd end
local function flatOf(ctx, aim: Vector3): Vector3
	local f = Vector3.new(aim.X, 0, aim.Z)
	return if f.Magnitude < 1e-3 then ctx.root.CFrame.LookVector else f.Unit
end
local function addRage(ctx, n: number)
	ctx.st.rage = math.clamp((ctx.st.rage or 0) + n, 0, 100)
	if math.abs(((ctx.ch:GetAttribute("Rage") :: number?) or -1) - ctx.st.rage) > 0.5 then ctx.ch:SetAttribute("Rage", ctx.st.rage) end
end
local function dmgMult(st: any): number return 1 + H.Rage.DamageMult * (st.rage or 0) / 100 end

-- One hit on an enemy: Rage-scaled damage, hit marker, Rage gain.
local function hit(ctx, target: Model, dmg: number)
	CombatService.damage(target, dmg * dmgMult(ctx.st), ctx.player or ctx.ch)
	ctx.hitMark()
	addRage(ctx, H.Rage.GainDealt)
end

function Hulk.onEquip(ctx)
	local st = ctx.st
	st.rage, st.worldEnd, st.leapStart, st.boulderStart, st.leaping, st.gen = 0, nil, nil, nil, nil, (st.gen or 0) + 1
	ctx.ch:SetAttribute("LeapStart", nil)
	ctx.ch:SetAttribute("BoulderStart", nil)
	ctx.ch:SetAttribute("Rage", 0)
	ctx.ch:SetAttribute("WorldUntil", nil)
end

-- Damage taken feeds Rage; Worldbreaker cuts it by 40%.
function Hulk.modifier(model: Model, st: any, amount: number, _src: Model?): number
	st.rage = math.clamp((st.rage or 0) + amount * H.Rage.GainTakenPerHp, 0, 100)
	model:SetAttribute("Rage", st.rage)
	return if worldOn(st) then H.World.DamageTaken else 1
end

local function smash(ctx, aim: Vector3)
	if ctx.onCd("1") then return end
	ctx.startCd("1", H.Smash.Cooldown)
	local flat = flatOf(ctx, aim)
	local pos = ctx.root.Position + flat * H.Smash.Reach
	local world = worldOn(ctx.st)
	-- Carve at chest height, not at the feet: a hole under Hulk would drop him through the floor he stands on.
	VoxelService.damageSphere(pos + Vector3.new(0, 1, 0), H.Smash.CarveRadius * (if world then H.World.CarveMult else 1), H.Smash.CarveDamage, ctx.ch)
	for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(pos, H.Smash.Radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		if CombatService.getTeam(m) == "Bot" and (CombatService.getHp(m) or 1e9) <= H.Smash.FlattenHp then
			CombatService.damage(m, 1e6, ctx.player or ctx.ch) -- flattened
			ctx.hitMark()
			addRage(ctx, H.Rage.GainDealt)
		else
			hit(ctx, m, H.Smash.Damage)
			if CombatService.getTeam(m) == "Doom" then
				CombatService.slow(m, H.Smash.Slow, H.Smash.SlowSeconds)
				if world then DoomService.interrupt(m); CombatService.stagger(m, H.World.StaggerSeconds) end
			end
		end
	end
	local ring = Instance.new("Part") -- shockwave ring (visual)
	ring.Shape, ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = Enum.PartType.Cylinder, true, false, false, false
	ring.Material, ring.Color, ring.Transparency = Enum.Material.Neon, Color3.fromRGB(110, 220, 90), 0.3
	ring.Size, ring.CFrame = Vector3.new(0.4, 2, 2), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring:SetAttribute("Fx", "Dust")
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.35), { Size = Vector3.new(0.4, H.Smash.Radius * 2, H.Smash.Radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
end

local function lerp(r: { number }, p: number): number return r[1] + (r[2] - r[1]) * p end
-- Floor under the feet by raycast (Humanoid.FloorMaterial is Air while the client holds PlatformStand during a scripted move).
local function grounded(ctx): boolean
	return EasyCast:rayCast(ctx.root.Position, Vector3.new(0, -(ctx.root.Size.Y / 2 + 4), 0), { params = ctx.excluding() }) ~= nil
end

-- Gamma Leap: press starts the charge (the HUD reads LeapStart), release jumps: more charge = farther, higher, harder landing.
local function leap(ctx, aim: Vector3, hold: boolean)
	local st = ctx.st
	if hold then
		if st.leapStart or st.leaping or ctx.onCd("2") or not grounded(ctx) then return end
		st.leapStart = os.clock()
		ctx.ch:SetAttribute("LeapStart", serverNow())
		return
	end
	if not st.leapStart then return end
	local p = math.clamp((os.clock() - st.leapStart) / H.Leap.MaxCharge, 0, 1)
	st.leapStart = nil
	ctx.ch:SetAttribute("LeapStart", nil)
	ctx.startCd("2", H.Leap.Cooldown)
	st.leaping = { p = p, from = os.clock() + 0.25, timeout = os.clock() + 5 }
	-- the client flies the whole arc itself (Mover "ballistic": launch velocity held for Seconds, then its own gravity, lands on the first floor)
	ctx.ballistic(flatOf(ctx, aim) * lerp(H.Leap.Forward, p) + Vector3.new(0, lerp(H.Leap.Up, p), 0), H.Leap.Seconds, 6)
end

-- Gamma Leap landing = an EXPLOSION that spreads: over Duration the hit radius and the carve radius grow from the centre to the full size
-- (set by the charge), each enemy is hurt once when the front reaches it.
local function landing(ctx, p: number)
	local pos = ctx.root.Position
	local R, C = lerp(H.Leap.Radius, p), lerp(H.Leap.Carve, p) * (if worldOn(ctx.st) then H.World.CarveMult else 1)
	local dmg = lerp(H.Leap.Damage, p)
	local gen, seen = ctx.st.gen, {} :: { [Model]: boolean }
	local e = Instance.new("Explosion") -- visual only
	e.Position, e.BlastRadius, e.BlastPressure, e.DestroyJointRadiusPercent = pos, R * 0.6, 0, 0
	e.Visible = false; e:SetAttribute("Fx", "Boom"); e:SetAttribute("FxColor", Color3.fromRGB(120, 235, 90)) -- cartoon blast on clients (Vfx)
	e.Parent = workspace
	local ball = Instance.new("Part") -- the spreading shock sphere (visual)
	ball.Shape, ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.Material, ball.Color, ball.Transparency = Enum.PartType.Ball, true, false, false, false, Enum.Material.ForceField, Color3.fromRGB(110, 230, 90), 0.4
	ball.Size, ball.Position, ball.Parent = Vector3.one * 2, pos, workspace
	TweenService:Create(ball, TweenInfo.new(H.Leap.Duration), { Size = Vector3.one * R * 2, Transparency = 1 }):Play()
	Debris:AddItem(ball, H.Leap.Duration + 0.1)
	local steps = H.Leap.Steps
	for i = 1, steps do
		task.delay(H.Leap.Duration * (i - 1) / steps, function()
			if ctx.st.gen ~= gen then return end
			local f = i / steps
			VoxelService.damageSphere(pos + Vector3.new(0, 3, 0), math.max(C * f, 2), H.Leap.CarveDamage, ctx.ch)
			for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(pos, R * f, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
				if not seen[m] then
					seen[m] = true
					hit(ctx, m, dmg)
					if p > 0.5 and CombatService.getTeam(m) == "Doom" then CombatService.slow(m, H.Smash.Slow, H.Smash.SlowSeconds) end
					if p > 0.5 and CombatService.getTeam(m) == "Bot" then CombatService.launch(m, pos, Config.Launch.Leap) end
					if p > 0.85 and CombatService.getTeam(m) == "Doom" and DoomService.interrupt(m) then CombatService.stagger(m, H.Clap.StaggerSeconds) end
				end
			end
		end)
	end
end

local function clap(ctx, aim: Vector3)
	if ctx.onCd("3") then return end
	ctx.startCd("3", H.Clap.Cooldown)
	local flat = flatOf(ctx, aim)
	local cf = CFrame.lookAt(ctx.root.Position, ctx.root.Position + flat) * CFrame.new(0, 0, -H.Clap.Range / 2)
	local world = worldOn(ctx.st)
	for _, m in EasyCast.modelsOf(EasyCast:overlapBox(cf, Vector3.new(H.Clap.Width, 8, H.Clap.Range), { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		hit(ctx, m, H.Clap.Damage)
		if CombatService.getTeam(m) == "Doom" then
			if DoomService.interrupt(m) then CombatService.stagger(m, if world then H.World.StaggerSeconds else H.Clap.StaggerSeconds) end
		else
			local r = m:FindFirstChild("HumanoidRootPart") :: BasePart? -- server-owned bots can be pushed from here
			if r and r:GetNetworkOwner() == nil then r.AssemblyLinearVelocity = flat * H.Clap.Push + Vector3.new(0, 15, 0) end
		end
	end
	-- the clap does not stop at the first wall: it breaks everything along its whole Range
	local d = H.Clap.CarveStep
	while d <= H.Clap.Range do
		VoxelService.damageSphere(ctx.root.Position + flat * d + Vector3.new(0, 2, 0), H.Clap.Carve * (if world then H.World.CarveMult else 1), H.Clap.CarveDamage, ctx.ch)
		d += H.Clap.CarveStep
	end
	for _, v in CombatService.inRadius("Survivor", ctx.root.Position, H.Clap.Range + 10) do -- snaps Arcane Chains
		if v:GetAttribute("ChainHp") then v:SetAttribute("ChainHp", 0) end
	end
	local wave = Instance.new("Part") -- the clap's wave (visual)
	wave.Anchored, wave.CanCollide, wave.CanQuery, wave.CanTouch, wave.Material = true, false, false, false, Enum.Material.ForceField
	wave.Size, wave.CFrame, wave.Color, wave.Transparency = Vector3.new(H.Clap.Width, 6, 1), cf * CFrame.new(0, 0, H.Clap.Range / 2), Color3.fromRGB(150, 255, 150), 0.3
	wave:SetAttribute("Fx", "Dust")
	wave.Parent = workspace
	TweenService:Create(wave, TweenInfo.new(0.3), { CFrame = cf * CFrame.new(0, 0, -H.Clap.Range / 2 - 1), Transparency = 1 }):Play()
	Debris:AddItem(wave, 0.35)
end

-- Boulder Throw: HOLD to charge (LeapStart-style meter: BoulderStart), throw on RELEASE. It rips a bit of ground, then flies the whole Range
-- (no stop on hit): Sweep smashes walls and hurts each enemy it passes once. Charge = bigger, harder, more destructive rock.
local function boulder(ctx, aim: Vector3, hold: boolean)
	local st = ctx.st
	if hold then
		if st.boulderStart or ctx.onCd("4") then return end
		st.boulderStart = os.clock()
		ctx.ch:SetAttribute("BoulderStart", serverNow())
		return
	end
	if not st.boulderStart then return end
	local p = math.clamp((os.clock() - st.boulderStart) / H.Boulder.MaxCharge, 0, 1)
	st.boulderStart = nil
	ctx.ch:SetAttribute("BoulderStart", nil)
	ctx.startCd("4", H.Boulder.Cooldown)
	local flat = flatOf(ctx, aim)
	local radius, carve, dmg = lerp(H.Boulder.Radius, p), lerp(H.Boulder.Carve, p), lerp(H.Boulder.Damage, p)
	VoxelService.damageSphere(ctx.root.Position + flat * 6, 3, H.Boulder.CarveDamage, ctx.ch) -- the ground it was ripped from
	local origin = ctx.root.Position + flat * 3 + Vector3.new(0, 3.5, 0)
	local landing = origin + aim * H.Boulder.Range
	local rock = Instance.new("Part")
	rock.Shape, rock.Size, rock.Anchored, rock.CanCollide, rock.CanQuery, rock.CanTouch = Enum.PartType.Ball, Vector3.one * radius * 2, true, false, false, false
	rock.Material, rock.Color, rock.Position = Enum.Material.Slate, Color3.fromRGB(110, 105, 100), origin
	rock:SetAttribute("Fx", "Boulder")
	rock.Parent = workspace
	local secs = math.max((landing - origin).Magnitude / H.Boulder.Speed, 0.05)
	TweenService:Create(rock, TweenInfo.new(secs, Enum.EasingStyle.Linear), { Position = landing }):Play()
	Debris:AddItem(rock, secs + 0.05)
	local gen = ctx.st.gen
	local seen: { [Model]: boolean } = {}
	local mult = if worldOn(ctx.st) then H.World.CarveMult else 1
	Sweep.run(origin, landing, H.Boulder.Speed, H.Boulder.Step, function() return ctx.st.gen == gen end, function(pt: Vector3)
		VoxelService.damageSphere(pt, carve * mult, H.Boulder.CarveDamage, ctx.ch)
		for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(pt, radius * 1.3, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
			if not seen[m] then seen[m] = true; hit(ctx, m, dmg) end
		end
	end)
end

local function ult(ctx)
	if ((ctx.ch:GetAttribute("UltCharge") :: number?) or 0) < 100 or ctx.onCd("U") then return end
	ctx.ch:SetAttribute("UltCharge", 0)
	ctx.startCd("U", H.World.Seconds)
	ctx.st.worldEnd = os.clock() + H.World.Seconds
	ctx.ch:SetAttribute("WorldUntil", serverNow() + H.World.Seconds)
end

-- M1: punches that also carve the wall in front of him.
function Hulk.m1(ctx, aim: Vector3)
	local hits = Melee.swing(ctx, H.Melee, aim, nil, function(m, dmg) hit(ctx, m, dmg) end)
	if not hits then return end
	local flat = flatOf(ctx, aim)
	VoxelService.damageSphere(ctx.root.Position + flat * (H.Melee.Range * 0.6) + Vector3.new(0, 1.5, 0), H.Melee.Carve * (if worldOn(ctx.st) then H.World.CarveMult else 1), H.Melee.CarveDamage, ctx.ch)
	if worldOn(ctx.st) then
		for _, m in hits do if CombatService.getTeam(m) == "Doom" and DoomService.interrupt(m) then CombatService.stagger(m, H.World.StaggerSeconds) end end
	end
end

function Hulk.use(ctx, slot: string, aim: Vector3, hold: boolean)
	if slot == "2" then return leap(ctx, aim, hold) end
	if slot == "4" then return boulder(ctx, aim, hold) end
	if not hold then return end
	if slot == "1" then smash(ctx, aim) elseif slot == "3" then clap(ctx, aim)
	elseif slot == "U" then ult(ctx) end
end

function Hulk.tick(ctx, dt: number)
	local st = ctx.st
	local lp = st.leaping
	if lp and os.clock() >= lp.from then -- landed (or never left the ground / timed out): the shockwave
		if (grounded(ctx) and ctx.root.AssemblyLinearVelocity.Y < 12) or os.clock() >= lp.timeout then st.leaping = nil; landing(ctx, lp.p) end
	end
	addRage(ctx, -H.Rage.Decay * dt)
	CombatService.treat(ctx.ch, "Moderate") -- Rage passive: immune to Light + Moderate bleed
	if (st.rage or 0) > 0 then CombatService.heal(ctx.ch, H.Rage.RegenHp * st.rage / 100 * dt) end
	if st.worldEnd then
		if os.clock() >= st.worldEnd then st.worldEnd = nil
		else CombatService.medkit(ctx.ch, 0) end -- Worldbreaker: no bleed of any tier, no limb injury
	end
end

return Hulk
