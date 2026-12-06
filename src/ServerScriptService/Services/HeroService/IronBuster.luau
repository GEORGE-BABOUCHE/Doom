--!strict
-- Iron Man's Hulkbuster (ultimate): while it lasts Iron Man has a COMPLETELY different kit, built for destruction:
--   M1 Buster Punch (heavy combo, breaks walls, 3rd hit staggers Doom), 1 Chest Beam (a huge piercing laser that burns through walls),
--   2 Siege Missiles (big missiles that burst on first contact), 3 Buster Clap (Hulk-like wide wave that does not stop at walls),
--   4 Rocket Slam (ground shockwave). Cooldown keys B1..B4 (HUD reads CdB1..CdB4).
-- When it ends (timer, or the armor is gone) Iron Man THROWS the suit the way he faces and it explodes where it lands (D.Va style).
-- Numbers: Config.Heroes.Iron.Buster (placeholders).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local CombatService = require(script.Parent.Parent.CombatService)
local DoomService = require(script.Parent.Parent.DoomService)
local VoxelService = require(script.Parent.Parent.VoxelService)
local Melee = require(script.Parent.Melee)

local B = Config.Heroes.Iron.Buster
local IronBuster = {}
local RED, GOLD, CYAN = Color3.fromRGB(190, 40, 40), Color3.fromRGB(235, 180, 60), Color3.fromRGB(120, 220, 255)

local function serverNow(): number return workspace:GetServerTimeNow() end
local function flatOf(ctx, aim: Vector3): Vector3
	local f = Vector3.new(aim.X, 0, aim.Z)
	return if f.Magnitude < 1e-3 then ctx.root.CFrame.LookVector else f.Unit
end

-- A boom: visual + voxel carve + damage to every enemy in the radius (+ optional Doom stagger).
local function explode(ctx, at: Vector3, radius: number, dmg: number, carve: number, carveDmg: number, stagger: number?)
	local e = Instance.new("Explosion") -- visual only
	e.Position, e.BlastRadius, e.BlastPressure, e.DestroyJointRadiusPercent = at, radius, 0, 0
	e.Visible = false; e:SetAttribute("Fx", "Boom"); e:SetAttribute("FxColor", Color3.fromRGB(255, 170, 70)) -- cartoon blast on clients (Vfx)
	e.Parent = workspace
	VoxelService.damageSphere(at, carve, carveDmg, ctx.ch)
	for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(at, radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		CombatService.damage(m, dmg, ctx.player or ctx.ch)
		CombatService.launch(m, at, Config.Launch.Explosion)
		if stagger and CombatService.getTeam(m) == "Doom" and DoomService.interrupt(m) then CombatService.stagger(m, stagger) end
		ctx.hitMark()
	end
end

local function wave(cf: CFrame, size: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Material, p.Color, p.Transparency, p.Size, p.CFrame = true, false, false, false, Enum.Material.ForceField, color, 0.3, size, cf
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 1, Size = size * 1.15 }):Play()
	Debris:AddItem(p, 0.4)
end

-- ---- entering / leaving ------------------------------------------------------------------------------------

-- The suit: red/gold placeholder armour, SCALE 1 = 17 studs tall (feet 9.3 studs below the pelvis). Parts are positioned around the pelvis (the PrimaryPart).
local SCALE = 0.6
local function buildSuit(): Model
	local suit = Instance.new("Model")
	suit.Name = "Hulkbuster"
	local function block(name: string, size: Vector3, offset: Vector3, color: Color3, neon: boolean?, ball: boolean?): Part
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.Size, p.Color, p.Material = name, true, false, false, size * SCALE, color, if neon then Enum.Material.Neon else Enum.Material.Metal
		if ball then p.Shape = Enum.PartType.Ball end
		p.CFrame = CFrame.new(offset * SCALE)
		p.Parent = suit
		return p
	end
	suit.PrimaryPart = block("Pelvis", Vector3.new(5, 2, 3.4), Vector3.zero, GOLD)
	block("Torso", Vector3.new(7.5, 6.5, 4.6), Vector3.new(0, 4.3, 0), RED)
	block("ChestPlate", Vector3.new(4.6, 3, 0.6), Vector3.new(0, 5.4, -2.5), GOLD)
	block("Reactor", Vector3.one * 1.8, Vector3.new(0, 4.7, -2.9), CYAN, true, true)
	block("Head", Vector3.new(3.2, 3, 3), Vector3.new(0, 8.9, 0), GOLD)
	block("Visor", Vector3.new(2.6, 0.7, 0.3), Vector3.new(0, 9, -1.6), CYAN, true)
	for _, sx in { -1, 1 } do
		block("Shoulder", Vector3.new(3.2, 3.2, 3.6), Vector3.new(sx * 5.3, 6.6, 0), RED)
		block("UpperArm", Vector3.new(2.4, 4, 2.6), Vector3.new(sx * 5.7, 3.6, 0), GOLD)
		block("Forearm", Vector3.new(2.9, 4, 2.9), Vector3.new(sx * 5.7, -0.3, -0.4), RED)
		block("Fist", Vector3.new(3.8, 3.2, 3.6), Vector3.new(sx * 5.7, -3.0, -0.6), GOLD)
		block("Thigh", Vector3.new(2.8, 4, 3), Vector3.new(sx * 1.8, -3, 0), RED)
		block("Shin", Vector3.new(3, 3.8, 3.2), Vector3.new(sx * 1.8, -6.5, 0), GOLD)
		block("Foot", Vector3.new(3.2, 1.4, 4.4), Vector3.new(sx * 1.8, -8.6, -0.6), RED)
	end
	return suit
end

-- Iron Man wears it for the whole ult: welded to the root (so it follows him and is part of his model: shots that hit it hit him), his own
-- body hidden. leave() takes it off again.
local function wear(ctx)
	local st = ctx.st
	st.hidden = {}
	for _, d in ctx.ch:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then st.hidden[d] = d.Transparency; d.Transparency = 1
		elseif d:IsA("Decal") and d.Transparency < 1 then st.hidden[d] = d.Transparency; d.Transparency = 1 end
	end
	local suit = buildSuit()
	suit:PivotTo(ctx.root.CFrame * CFrame.new(0, 9.3 * SCALE - 3, 0)) -- feet on the floor (R6 root = 3 studs above it)
	for _, p in suit:GetChildren() do
		if p:IsA("BasePart") then
			p.Anchored, p.Massless = false, true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = ctx.root, p, p
		end
	end
	suit.Parent = ctx.ch
	st.suit = suit
end

function IronBuster.leave(ctx)
	local st = ctx.st
	if st.suit then st.suit:Destroy(); st.suit = nil end
	if st.hidden then
		for d, tr in st.hidden do if d.Parent then (d :: any).Transparency = tr end end
		st.hidden = nil
	end
end

function IronBuster.enter(ctx)
	local st = ctx.st
	st.beamEnd, st.beamNext, st.beamN = nil, 0, 0
	for _, k in { "B1", "B2", "B3", "B4" } do ctx.ch:SetAttribute("Cd" .. k, 0); st.cd[k] = 0 end
	IronBuster.leave(ctx)
	wear(ctx)
end

-- The suit is thrown the way Iron Man faces and explodes where it lands.
function IronBuster.exit(ctx)
	local st = ctx.st
	if st.beamEnd then st.beamEnd = nil; ctx.ch:SetAttribute("BeamUntil", nil); if st.beamPart then st.beamPart:Destroy(); st.beamPart = nil end end
	CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed)
	local flat = flatOf(ctx, ctx.root.CFrame.LookVector)
	IronBuster.leave(ctx)
	local p0 = ctx.root.Position + flat * 4 + Vector3.new(0, 6, 0)
	local p1 = p0 + flat * B.Throw.Distance
	local down = EasyCast:rayCast(p1 + Vector3.new(0, 60, 0), Vector3.new(0, -140, 0), { params = ctx.excluding() })
	if down then p1 = down.Position + Vector3.new(0, 6, 0) end
	local suit = buildSuit()
	for _, p in suit:GetChildren() do if p:IsA("BasePart") then p.CanQuery = false end end
	suit.Parent = workspace
	local t, conn = 0, nil :: RBXScriptConnection?
	conn = RunService.Heartbeat:Connect(function(dt: number)
		t += dt
		local f = math.min(t / B.Throw.Seconds, 1)
		local pos = p0:Lerp(p1, f) + Vector3.new(0, B.Throw.Height * 4 * f * (1 - f), 0) -- a thrown arc
		suit:PivotTo(CFrame.lookAt(pos, pos + flat) * CFrame.Angles(f * math.rad(540), 0, 0)) -- tumbling
		if f >= 1 then
			if conn then conn:Disconnect() end
			suit:Destroy()
			explode(ctx, pos, B.Throw.Radius, B.Throw.Damage, B.Throw.Carve, B.Throw.CarveDamage, B.Throw.StaggerSeconds)
			local ring = Instance.new("Part") -- fireball
			ring.Shape, ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.Material, ring.Color, ring.Transparency = Enum.PartType.Ball, true, false, false, false, Enum.Material.Neon, Color3.fromRGB(255, 150, 50), 0.2
			ring.Size, ring.Position, ring.Parent = Vector3.one * 4, pos, workspace
			TweenService:Create(ring, TweenInfo.new(0.5), { Size = Vector3.one * B.Throw.Radius * 2, Transparency = 1 }):Play()
			Debris:AddItem(ring, 0.6)
		end
	end)
end

-- ---- abilities ---------------------------------------------------------------------------------------------

function IronBuster.m1(ctx, aim: Vector3)
	local hits, combo = Melee.swing(ctx, B.Punch, aim)
	if not hits then return end
	local flat = flatOf(ctx, aim)
	VoxelService.damageSphere(ctx.root.Position + flat * (B.Punch.Range * 0.6) + Vector3.new(0, 1.5, 0), B.Punch.Carve, B.Punch.CarveDamage, ctx.ch)
	if combo == #B.Punch.Damage then
		for _, m in hits do if CombatService.getTeam(m) == "Doom" and DoomService.interrupt(m) then CombatService.stagger(m, B.Punch.StaggerSeconds) end end
	end
end

local function beam(ctx)
	local st = ctx.st
	if st.beamEnd or ctx.onCd("B1") then return end
	ctx.startCd("B1", B.Beam.Cooldown)
	st.beamEnd, st.beamNext, st.beamN = os.clock() + B.Beam.Seconds, 0, 0
	ctx.ch:SetAttribute("BeamUntil", serverNow() + B.Beam.Seconds)
	CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed * B.Beam.MoveMult)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color, p.Transparency = true, false, false, false, false, Enum.Material.Neon, Color3.fromRGB(255, 70, 50), 0.25
	p.Parent = workspace
	st.beamPart = p
end

local function beamTick(ctx)
	local st = ctx.st
	st.beamNext = os.clock() + B.Beam.Tick
	st.beamN += 1
	local origin = ctx.root.Position + Vector3.new(0, 2, 0)
	local dir = st.aim
	local cf = CFrame.lookAt(origin, origin + dir) * CFrame.new(0, 0, -B.Beam.Range / 2)
	if st.beamPart then st.beamPart.Size, st.beamPart.CFrame = Vector3.new(B.Beam.Width * 0.6, B.Beam.Width * 0.6, B.Beam.Range), cf end
	for _, m in EasyCast.modelsOf(EasyCast:overlapBox(cf, Vector3.new(B.Beam.Width, B.Beam.Width, B.Beam.Range), { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		local sh = ((m:GetAttribute("Shield") :: number?) or 0) > 0
		CombatService.damage(m, B.Beam.Damage * (if sh then B.Beam.ShieldMult else 1), ctx.player or ctx.ch)
		ctx.hitMark()
	end
	if st.beamN % 4 == 0 then -- burns through walls (every 4th tick, along the first part of the beam)
		local d = B.Beam.CarveStep
		while d <= B.Beam.CarveRange do
			VoxelService.damageSphere(origin + dir * d, B.Beam.Carve, B.Beam.CarveDamage, ctx.ch)
			d += B.Beam.CarveStep
		end
	end
end

local function siege(ctx)
	if ctx.onCd("B2") then return end
	ctx.startCd("B2", B.Missiles.Cooldown)
	local gen = ctx.st.gen
	for i = 1, B.Missiles.Count do
		task.delay((i - 1) * B.Missiles.Interval, function()
			if ctx.st.gen ~= gen or not CombatService.isAlive(ctx.ch) then return end
			local origin = ctx.root.Position + Vector3.new(0, 3, 0)
			local aim = ctx.st.aim
			local hit = EasyCast:rayCast(origin, aim * B.Missiles.Range, { params = ctx.excluding() }) -- it bursts on first contact
			local to = if hit then hit.Position else origin + aim * B.Missiles.Range
			local p = Instance.new("Part")
			p.Shape, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Material, p.Color = Enum.PartType.Block, Vector3.new(1.4, 1.4, 4.5), true, false, false, false, Enum.Material.Neon, GOLD
			p.CFrame = CFrame.lookAt(origin, to)
			p.Parent = workspace
			local secs = math.max((to - origin).Magnitude / B.Missiles.Speed, 0.05)
			TweenService:Create(p, TweenInfo.new(secs, Enum.EasingStyle.Linear), { Position = to }):Play()
			Debris:AddItem(p, secs + 0.05)
			task.delay(secs, function()
				if ctx.st.gen ~= gen then return end
				explode(ctx, to, B.Missiles.Splash, B.Missiles.Damage, B.Missiles.Carve, B.Missiles.CarveDamage)
			end)
		end)
	end
end

local function clap(ctx, aim: Vector3)
	if ctx.onCd("B3") then return end
	ctx.startCd("B3", B.Clap.Cooldown)
	local flat = flatOf(ctx, aim)
	local cf = CFrame.lookAt(ctx.root.Position, ctx.root.Position + flat) * CFrame.new(0, 0, -B.Clap.Range / 2)
	for _, m in EasyCast.modelsOf(EasyCast:overlapBox(cf, Vector3.new(B.Clap.Width, 10, B.Clap.Range), { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		CombatService.damage(m, B.Clap.Damage, ctx.player or ctx.ch)
		ctx.hitMark()
		if CombatService.getTeam(m) == "Doom" then
			if DoomService.interrupt(m) then CombatService.stagger(m, B.Clap.StaggerSeconds) end
		else
			local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and r:GetNetworkOwner() == nil then r.AssemblyLinearVelocity = flat * B.Clap.Push + Vector3.new(0, 15, 0) end
		end
	end
	local d = B.Clap.Step -- does not stop at walls: breaks everything along its whole Range
	while d <= B.Clap.Range do
		VoxelService.damageSphere(ctx.root.Position + flat * d + Vector3.new(0, 2, 0), B.Clap.Carve, B.Clap.CarveDamage, ctx.ch)
		d += B.Clap.Step
	end
	for _, v in CombatService.inRadius("Survivor", ctx.root.Position, B.Clap.Range + 10) do if v:GetAttribute("ChainHp") then v:SetAttribute("ChainHp", 0) end end
	wave(cf, Vector3.new(B.Clap.Width, 8, B.Clap.Range), GOLD)
end

local function slam(ctx)
	if ctx.onCd("B4") then return end
	ctx.startCd("B4", B.Slam.Cooldown)
	local pos = ctx.root.Position
	VoxelService.damageSphere(pos + Vector3.new(0, 1, 0), B.Slam.Carve, B.Slam.CarveDamage, ctx.ch)
	for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(pos, B.Slam.Radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		if CombatService.getTeam(m) == "Bot" and (CombatService.getHp(m) or 1e9) <= B.Slam.FlattenHp then
			CombatService.damage(m, 1e6, ctx.player or ctx.ch)
		else
			CombatService.damage(m, B.Slam.Damage, ctx.player or ctx.ch)
			if CombatService.getTeam(m) == "Doom" then CombatService.slow(m, B.Slam.Slow, B.Slam.SlowSeconds) end
		end
		ctx.hitMark()
	end
	local ring = Instance.new("Part")
	ring.Shape, ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.Material, ring.Color, ring.Transparency = Enum.PartType.Cylinder, true, false, false, false, Enum.Material.Neon, GOLD, 0.3
	ring.Size, ring.CFrame = Vector3.new(0.4, 2, 2), CFrame.new(pos - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.4), { Size = Vector3.new(0.4, B.Slam.Radius * 2, B.Slam.Radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.45)
end

function IronBuster.use(ctx, slot: string, aim: Vector3)
	if slot == "1" then beam(ctx) elseif slot == "2" then siege(ctx) elseif slot == "3" then clap(ctx, aim) elseif slot == "4" then slam(ctx) end
end

function IronBuster.tick(ctx, _dt: number)
	local st = ctx.st
	if st.beamEnd then
		if os.clock() >= st.beamEnd then
			st.beamEnd = nil
			ctx.ch:SetAttribute("BeamUntil", nil)
			if st.beamPart then st.beamPart:Destroy(); st.beamPart = nil end
			CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed)
		elseif os.clock() >= st.beamNext then beamTick(ctx) end
	end
end

return IronBuster
