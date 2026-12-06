--!strict
-- Spider-Man (GDD 7). Passive Spider-Sense (HeroService: a direction flash when Doom starts an attack nearby); wall cling is not built.
-- 1 Web Swing (HOLD: tether to a surface, the owning client does the pendulum, see HeroController), 2 Web Shooters (hitscan web: stacking
-- slow on Doom, binds weak bots, any damage interrupts a healing Doombot), 3 Web Bomb (stuns Doom, immobilizes bots), 4 Web Strike (zip
-- to a target; breaks a Chain by zipping to the chained ally), U Maximum Spider (flurry + heavy slow + webs every nearby bot).
-- Hit checks: spherecast (shooters, strike), sphere overlap (bomb, ult), ray (swing anchor). Numbers: Config.Heroes.Spider.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local CombatService = require(script.Parent.Parent.CombatService)
local DoomService = require(script.Parent.Parent.DoomService)
local Melee = require(script.Parent.Melee)

local S = Config.Heroes.Spider
local Spider = {}
local WHITE = Color3.new(1, 1, 1)
local stacks: { [Model]: { n: number, untilT: number } } = {}
local bound: { [Model]: number } = {}

local function serverNow(): number return workspace:GetServerTimeNow() end
local function isBot(m: Model): boolean return CombatService.getTeam(m) == "Bot" end

-- Roots a bot for secs (a later bind extends it). Heavy bots (Doom) are never bound: they get slows/staggers instead.
local function bind(m: Model, secs: number)
	if not isBot(m) then return end
	local untilT = os.clock() + secs
	if (bound[m] or 0) >= untilT then return end
	bound[m] = untilT
	CombatService.setRooted(m, true)
	task.delay(secs, function()
		if bound[m] == untilT then bound[m] = nil; if m.Parent then CombatService.setRooted(m, false) end end
	end)
end

local function releaseSwing(ctx)
	local st = ctx.st
	if not st.swingEnd then return end
	st.swingEnd = nil
	ctx.ch:SetAttribute("SwingAnchor", nil)
	ctx.startCd("1", S.Swing.Cooldown)
end

function Spider.onEquip(ctx)
	local st = ctx.st
	st.gen, st.swingEnd, st.maxEnd, st.maxNext, st.strikeGen = (st.gen or 0) + 1, nil, nil, 0, 0
	ctx.ch:SetAttribute("SwingAnchor", nil)
end

-- Grappling hook: press to fire at the aim point; if it catches, the client reels the hero to the anchor at Swing.Speed (A to B);
-- release the key to let go. A miss still fires (the line flies out) and only costs MissCooldown.
local function swing(ctx, aim: Vector3, hold: boolean)
	if not hold then return releaseSwing(ctx) end -- let go of the key = let go of the line
	if ctx.st.swingEnd or ctx.onCd("1") then return end
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local hit = EasyCast:rayCast(origin, aim * S.Swing.Range, { params = ctx.excluding() })
	if not hit then
		ctx.trail(origin, origin + aim * S.Swing.Range, WHITE)
		ctx.startCd("1", S.Swing.MissCooldown)
		return
	end
	ctx.st.swingEnd = os.clock() + hit.Distance / S.Swing.Speed + 0.4
	ctx.ch:SetAttribute("SwingAnchor", hit.Position)
end

local function shooters(ctx, aim: Vector3)
	if ctx.onCd("2") then return end
	ctx.startCd("2", S.Shooter.Cooldown)
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local hit = EasyCast:sphereCast(origin, S.Shooter.Radius, aim * S.Shooter.Range, { params = ctx.excluding() })
	local to = if hit then hit.Position else origin + aim * S.Shooter.Range
	ctx.trail(origin, to, WHITE)
	local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if not (m and ctx.enemy(m)) then return end
	CombatService.damage(m, S.Shooter.Damage, ctx.player or ctx.ch) -- also cancels a Doombot's healing channel
	ctx.hitMark()
	if isBot(m) then
		if (CombatService.getHp(m) or 1e9) <= S.Shooter.WeakBotHp then bind(m, S.Shooter.BindSeconds) end
	else -- Doom: each web stacks the slow (Slow^n, up to MaxStacks), refreshed while you keep hitting
		local s = stacks[m]
		local n = if s and s.untilT > os.clock() then math.min(S.Shooter.MaxStacks, s.n + 1) else 1
		stacks[m] = { n = n, untilT = os.clock() + S.Shooter.StackSeconds }
		CombatService.slow(m, S.Shooter.Slow ^ n, S.Shooter.StackSeconds)
		m:SetAttribute("WebStacks", n)
	end
end

local function bomb(ctx, aim: Vector3)
	if ctx.onCd("3") then return end
	ctx.startCd("3", S.Bomb.Cooldown)
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local hit = EasyCast:rayCast(origin, aim * S.Bomb.Range, { params = ctx.excluding() })
	local at = if hit then hit.Position else origin + aim * S.Bomb.Range
	ctx.trail(origin, at, WHITE)
	local blob = Instance.new("Part")
	blob.Shape, blob.Size, blob.Anchored, blob.CanCollide, blob.CanQuery, blob.CanTouch = Enum.PartType.Ball, Vector3.one * S.Bomb.Radius * 2, true, false, false, false
	blob.Material, blob.Color, blob.Transparency, blob.Position = Enum.Material.ForceField, WHITE, 0.4, at
	blob:SetAttribute("Fx", "Web")
	blob.Parent = workspace
	game:GetService("Debris"):AddItem(blob, 1.2)
	for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(at, S.Bomb.Radius, { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy) do
		if isBot(m) then bind(m, S.Bomb.BotRoot) else DoomService.interrupt(m); CombatService.stagger(m, S.Bomb.StunSeconds) end
		ctx.hitMark()
	end
end

-- Web Strike: zip toward the first enemy (or a chained ally, which frees them) and hit it on arrival, then bounce back.
local function strike(ctx, aim: Vector3)
	if ctx.onCd("4") then return end
	local origin = ctx.root.Position + Vector3.new(0, 1.5, 0)
	local hit = EasyCast:sphereCast(origin, S.Strike.Radius, aim * S.Strike.Range, { params = ctx.excluding() })
	local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	local ally = m ~= nil and CombatService.getTeam(m) == "Survivor" and m:GetAttribute("ChainHp") ~= nil
	local target: Model? = if m and (ally or ctx.enemy(m)) then m else nil -- no target: the strike still zips to the aim point (a wall or thin air)
	ctx.startCd("4", S.Strike.Cooldown)
	local dist = math.max((if hit then hit.Distance else S.Strike.Range) - 2, 1)
	local dir = ((if hit then hit.Position else origin + aim * S.Strike.Range) - origin).Unit
	local secs = dist / S.Strike.Speed
	ctx.burst(dir * S.Strike.Speed, secs)
	local gen = ctx.st.gen
	task.delay(secs, function()
		if ctx.st.gen ~= gen or not CombatService.isAlive(ctx.ch) then return end
		if not target then return end
		if ally then
			target:SetAttribute("ChainHp", 0) -- breaks the chain
		elseif CombatService.isAlive(target) then
			CombatService.damage(target, S.Strike.Damage, ctx.player or ctx.ch)
			ctx.hitMark()
			ctx.burst(-dir * S.Strike.Bounce + Vector3.new(0, 12, 0), S.Strike.BounceSeconds) -- bounces back
		end
	end)
end

local function ult(ctx)
	if ((ctx.ch:GetAttribute("UltCharge") :: number?) or 0) < 100 or ctx.onCd("U") then return end
	ctx.ch:SetAttribute("UltCharge", 0)
	ctx.startCd("U", S.Max.Seconds)
	local st = ctx.st
	st.maxEnd, st.maxNext = os.clock() + S.Max.Seconds, 0
	ctx.ch:SetAttribute("MaxUntil", serverNow() + S.Max.Seconds)
	CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed * S.Max.SpeedMult)
	for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(ctx.root.Position, S.Max.Range * 1.5), ctx.enemy) do
		bind(m, S.Max.BotRoot) -- "webs all nearby bots"
	end
end

function Spider.m1(ctx, aim: Vector3)
	Melee.swing(ctx, S.Melee, aim)
end

function Spider.use(ctx, slot: string, aim: Vector3, hold: boolean)
	if slot == "1" then swing(ctx, aim, hold)
	elseif not hold then return
	elseif slot == "2" then shooters(ctx, aim) elseif slot == "3" then bomb(ctx, aim) elseif slot == "4" then strike(ctx, aim) elseif slot == "U" then ult(ctx) end
end

function Spider.tick(ctx, _dt: number)
	local st = ctx.st
	if st.swingEnd and (os.clock() >= st.swingEnd or not st.held["1"] or CombatService.isDowned(ctx.ch)) then releaseSwing(ctx) end
	if st.maxEnd then
		if os.clock() >= st.maxEnd then
			st.maxEnd = nil
			CombatService.setBaseSpeed(ctx.ch, Config.Soldier.WalkSpeed)
		elseif os.clock() >= st.maxNext then -- the flurry: ticks of damage + a heavy slow on Doom, and any bot that wandered in is webbed
			st.maxNext = os.clock() + S.Max.Tick
			for _, m in EasyCast.modelsOf(EasyCast:overlapSphere(ctx.root.Position, S.Max.Range), ctx.enemy) do
				CombatService.damage(m, S.Max.Damage, ctx.player or ctx.ch)
				if isBot(m) then bind(m, S.Max.BotRoot) else CombatService.slow(m, S.Max.DoomSlow, S.Max.Tick * 2) end
				ctx.hitMark()
			end
		end
	end
end

return Spider
