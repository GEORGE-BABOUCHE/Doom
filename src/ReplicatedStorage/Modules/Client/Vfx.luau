--!strict
-- Cartoon VFX (client only): flat neon shapes + toon particles, one colour set per character: Doom + Doombots gamma
-- green, Captain blue + white stars, Thor lightning blue + gold, Hulk gamma green + dust, Iron cyan repulsors + orange
-- thrusters, Spider white webs, Soldiers warm yellow. Entry points:
--  * Vfx.act(kind, model, hero, style, mirror): the one-shot CharacterAnim just started, timed to its strike frame;
--  * Vfx.Start(): state effects each frame (flight jets, Overload / Worldbreaker / storm / rally / peak / Max auras, Doom's
--    energy shield bubble, heal + revive sparkles, slide and heavy-step dust) and decorations for server effect parts
--    tagged with an "Fx" attribute (the thrown shield and hammer drawn as their models with trails, grenade, missiles,
--    webs, bolts, cartoon explosions in place of Roblox's Explosion look);
--  * helpers for CombatFx / CharacterAnim / HitFx: burst, flash, ring, bolt, trail, dust, debris, muzzle.
-- TEX: Roblox built-in particle textures as stand-ins. The toon set made for this game is art/vfx/*.png (NOT uploaded):
-- upload them and put their rbxassetid:// here (same keys).
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Props = require(script.Parent.Parent.Shared.Props)

local Vfx = {}
local P = "rbxasset://textures/particles/"
local TEX = {
	puff = P .. "smoke_main.dds", -- art/vfx/puff.png
	smoke = P .. "smoke_main.dds", -- art/vfx/smoke.png
	sparkle = P .. "sparkles_main.dds", -- art/vfx/sparkle.png
	star = P .. "sparkles_main.dds", -- art/vfx/star.png
	spark = P .. "fire_sparks_main.dds", -- art/vfx/spark.png
	ring = P .. "explosion01_shockwave_main.dds", -- art/vfx/ring.png
	glow = P .. "forcefield_glow_main.dds", -- art/vfx/glow.png
	web = P .. "sparkles_main.dds", -- art/vfx/web.png
	square = P .. "SquareParticle.png", -- art/vfx/square.png
	flame = P .. "fire_main.dds", -- art/vfx/flame.png
}
Vfx.TEX = TEX
local C = Color3.fromRGB
local COL = {
	Doom = C(90, 255, 130), DoomCore = C(215, 255, 225), Captain = C(110, 165, 255), Star = C(245, 245, 255), CapRed = C(235, 60, 70),
	Thor = C(140, 200, 255), ThorGold = C(255, 215, 110), Hulk = C(120, 235, 90), Iron = C(160, 235, 255), IronFire = C(255, 165, 60),
	Spider = C(245, 245, 250), SpiderRed = C(225, 40, 50), Soldier = C(255, 210, 110), Dust = C(214, 200, 176), Heal = C(120, 255, 150), Revive = C(255, 230, 120),
}
Vfx.COL = COL
local HERO_COL: { [string]: Color3 } = { Captain = COL.Captain, Thor = COL.Thor, Hulk = COL.Hulk, Iron = COL.Iron, Spider = COL.Spider }
local RAINBOW = { C(255, 80, 80), C(255, 170, 60), C(255, 235, 90), C(110, 235, 110), C(90, 170, 255), C(170, 110, 255) }

local function kp(t: number, v: number): NumberSequenceKeypoint return NumberSequenceKeypoint.new(t, v) end
local FADE = NumberSequence.new({ kp(0, 0), kp(0.65, 0.15), kp(1, 1) })

local folder: Folder? = nil
local function fx(): Folder
	if not (folder and folder.Parent) then
		local f = Instance.new("Folder")
		f.Name = "ClientFx"
		f.Parent = workspace
		folder = f
	end
	return folder :: Folder
end

local function bare(p: BasePart)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
end

-- an invisible anchored holder at `pos`, emitting along `dir` (or up)
local function holder(pos: Vector3, dir: Vector3?): (Part, Attachment)
	local p = Instance.new("Part")
	bare(p)
	p.Transparency, p.Size = 1, Vector3.one * 0.2
	p.CFrame = if dir and dir.Magnitude > 1e-3 then CFrame.lookAt(pos, pos + dir) else CFrame.new(pos)
	local a = Instance.new("Attachment")
	a.Parent = p
	p.Parent = fx()
	return p, a
end

type Burst = { tex: string, color: Color3, n: number, speed: NumberRange?, size: number, life: number, spread: number?, drag: number?,
	accel: Vector3?, dir: Vector3?, rot: number?, emission: number?, flat: boolean? }

local function emitter(o: Burst): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = o.tex, ColorSequence.new(o.color)
	e.LightEmission, e.LightInfluence = (o.emission or 0.7) * 0.55, 0 -- below 0.6 the tint survives (additive 1 bleaches to white)
	e.Size = NumberSequence.new({ kp(0, o.size), kp(1, o.size * 0.2) })
	e.Transparency = FADE
	e.Lifetime = NumberRange.new(o.life * 0.6, o.life)
	e.Speed = o.speed or NumberRange.new(8, 16)
	local sp = o.spread or 180
	e.SpreadAngle = Vector2.new(sp, sp)
	e.Drag = o.drag or 4
	e.Acceleration = o.accel or Vector3.zero
	e.Rotation = NumberRange.new(0, 360)
	local r = o.rot or 160
	e.RotSpeed = NumberRange.new(-r, r)
	e.EmissionDirection = if o.dir then Enum.NormalId.Front else Enum.NormalId.Top
	if o.flat then e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular end
	e.Enabled = false
	return e
end

-- One-shot particle burst at `pos` (emits along o.dir when given).
function Vfx.burst(pos: Vector3, o: Burst)
	local p, a = holder(pos, o.dir)
	local e = emitter(o)
	e.Parent = a
	e:Emit(o.n)
	Debris:AddItem(p, o.life + 0.3)
end

-- A neon ball that pops and fades, with a light.
function Vfx.flash(pos: Vector3, color: Color3, size: number, time: number)
	local p = Instance.new("Part")
	bare(p)
	p.Shape, p.Material, p.Color, p.Size, p.Position = Enum.PartType.Ball, Enum.Material.Neon, color, Vector3.one * size, pos
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range = color, 1.2, math.min(size * 2.5, 24)
	l.Parent = p
	p.Parent = fx()
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { Size = Vector3.one * size * 1.8, Transparency = 1 }):Play()
	TweenService:Create(l, info, { Brightness = 0 }):Play()
	Debris:AddItem(p, time + 0.05)
end

-- A flat cartoon shockwave lying across `up`: a ring of neon segments flying out to `radius`, thinning and fading.
function Vfx.ring(pos: Vector3, up: Vector3, radius: number, color: Color3, time: number)
	local N = 20
	local basis = CFrame.lookAt(pos, pos + up) -- -Z = up: the ring lies in this frame's XY plane
	local thick = math.max(radius * 0.08, 0.25)
	local start = radius * 0.2
	local info = TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	for i = 1, N do
		local ang = (i / N) * math.pi * 2
		local function at(r: number): CFrame return basis * CFrame.Angles(0, 0, ang) * CFrame.new(r, 0, 0) end
		local p = Instance.new("Part")
		bare(p)
		p.Material, p.Color, p.Transparency = Enum.Material.Neon, color, 0.1
		p.Size = Vector3.new(thick, 2 * math.pi * start / N * 1.15, thick * 0.6)
		p.CFrame = at(start)
		p.Parent = fx()
		TweenService:Create(p, info, { CFrame = at(radius), Size = Vector3.new(thick * 0.4, 2 * math.pi * radius / N * 1.15, thick * 0.3), Transparency = 1 }):Play()
		Debris:AddItem(p, time + 0.05)
	end
end

-- Zigzag lightning a -> b out of neon blocks, flickering out over `life`.
function Vfx.bolt(a: Vector3, b: Vector3, color: Color3, width: number, life: number)
	local d = b - a
	local len = d.Magnitude
	if len < 0.1 then return end
	local n = math.clamp(math.floor(len / 2.5), 3, 12)
	local side = d:Cross(Vector3.yAxis)
	side = if side.Magnitude < 1e-3 then Vector3.xAxis else side.Unit
	local up2 = side:Cross(d.Unit)
	local prev = a
	for i = 1, n do
		local t = i / n
		local nxt = a + d * t
		if i < n then nxt += (side * (math.random() - 0.5) + up2 * (math.random() - 0.5)) * len * 0.12 end
		local seg = Instance.new("Part")
		bare(seg)
		local sl = (nxt - prev).Magnitude
		seg.Material, seg.Color, seg.Size = Enum.Material.Neon, color, Vector3.new(width, width, sl)
		seg.CFrame = CFrame.lookAt(prev, nxt) * CFrame.new(0, 0, -sl / 2)
		seg.Parent = fx()
		TweenService:Create(seg, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(width * 0.3, width * 0.3, sl) }):Play()
		Debris:AddItem(seg, life + 0.05)
		prev = nxt
	end
end

-- A ribbon trail behind a moving part (no texture: flat colour fading out).
function Vfx.trail(part: BasePart, color: Color3, width: number, life: number): Trail
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, width / 2, 0), Vector3.new(0, -width / 2, 0)
	a0.Parent, a1.Parent = part, part
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.Color, t.Lifetime = a0, a1, ColorSequence.new(color), life
	t.LightEmission, t.FaceCamera = 0.8, true
	t.Transparency = NumberSequence.new({ kp(0, 0.15), kp(1, 1) })
	t.WidthScale = NumberSequence.new({ kp(0, 1), kp(1, 0.2) })
	t.Parent = part
	return t
end

-- Toon dust puffs kicked up around a ground point.
function Vfx.dust(pos: Vector3, scale: number, n: number?, color: Color3?)
	Vfx.burst(pos, { tex = TEX.puff, color = color or COL.Dust, n = n or 10, speed = NumberRange.new(5 * scale, 11 * scale), size = 2.2 * scale,
		life = 0.9, spread = 80, drag = 3, accel = Vector3.new(0, 2, 0), rot = 60, emission = 0.1 })
end

-- Chunky debris cubes thrown up from a point.
function Vfx.debris(pos: Vector3, color: Color3, n: number, scale: number)
	Vfx.burst(pos, { tex = TEX.square, color = color, n = n, speed = NumberRange.new(18 * scale, 32 * scale), size = 0.9 * scale, life = 1.2,
		spread = 45, drag = 0.5, accel = Vector3.new(0, -70 * scale, 0), rot = 400, emission = 0 })
end

-- Muzzle: a star flash + a few sparks down the barrel.
function Vfx.muzzle(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or COL.Soldier
	Vfx.burst(pos, { tex = TEX.star, color = c, n = 1, speed = NumberRange.new(0), size = 1.6, life = 0.07, spread = 0, rot = 0, emission = 1 })
	Vfx.burst(pos, { tex = TEX.spark, color = c, n = 3, speed = NumberRange.new(25, 40), size = 0.35, life = 0.12, spread = 12, dir = dir, emission = 1 })
end

-- Cartoon explosion: flash, flat ring, puffs, sparks, debris.
function Vfx.boom(pos: Vector3, color: Color3, radius: number)
	local s = math.max(radius / 10, 0.4)
	Vfx.flash(pos, color, radius * 0.7, 0.28)
	Vfx.ring(pos, Vector3.yAxis, radius * 1.1, color, 0.45)
	Vfx.burst(pos, { tex = TEX.smoke, color = C(235, 230, 220), n = 14, speed = NumberRange.new(10 * s, 22 * s), size = 4 * s, life = 1.1, spread = 180, drag = 3.5, accel = Vector3.new(0, 6, 0), rot = 50, emission = 0.15 })
	Vfx.burst(pos, { tex = TEX.spark, color = color, n = 16, speed = NumberRange.new(30 * s, 55 * s), size = 0.6 * s, life = 0.5, spread = 180, drag = 2, emission = 1 })
	Vfx.debris(pos, C(120, 116, 130), 10, s)
end

-- ---- one-shots ---------------------------------------------------------------------------------------------------------

local function hand(m: Model, right: boolean): Vector3?
	local arm = m:FindFirstChild(if right then "Right Arm" else "Left Arm") :: BasePart?
	return if arm then arm.CFrame * Vector3.new(0, -arm.Size.Y / 2, 0) else nil
end
local function prop(m: Model, name: string): Vector3?
	local c = m:FindFirstChild("Costume")
	local p = c and c:FindFirstChild(name) :: BasePart?
	return if p then p.Position else nil
end
local function later(t: number, fn: () -> ()) task.delay(t, fn) end

-- kind = CharacterAnim act kind; style "Doom" for Doom / Doombots; mirror = the left-arm punch
function Vfx.act(kind: string, m: Model, hero: string?, style: string, mirror: boolean?)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local s = m:GetScale()
	local col = if style == "Doom" then COL.Doom else HERO_COL[hero or ""] or COL.Soldier
	local function fwd(): Vector3 return root.CFrame.LookVector end
	local function feet(): Vector3 return root.Position - Vector3.new(0, 2.9 * s, 0) end
	if kind == "Punch" then
		later(0.13, function()
			local p = hand(m, not mirror)
			if not p then return end
			Vfx.flash(p, col, 1.1 * s, 0.16)
			Vfx.burst(p, { tex = TEX.spark, color = col, n = 8, speed = NumberRange.new(16 * s, 28 * s), size = 0.45 * s, life = 0.25, spread = 35, dir = fwd(), emission = 1 })
			if style == "Doom" or hero == "Hulk" then Vfx.ring(p, fwd(), 2.6 * s, col, 0.22) end
		end)
	elseif kind == "Strike" then -- Thor's hammer: lightning off the head
		later(0.16, function()
			local p = prop(m, "HammerHead") or hand(m, true)
			if not p then return end
			Vfx.flash(p, COL.Thor, 1.6 * s, 0.2)
			for _ = 1, 3 do Vfx.bolt(p, p + (fwd() * 3 + Vector3.new(math.random() - 0.5, math.random() - 0.6, math.random() - 0.5) * 6) * s, COL.Thor, 0.18 * s, 0.22) end
			Vfx.burst(p, { tex = TEX.spark, color = COL.ThorGold, n = 10, speed = NumberRange.new(14 * s, 26 * s), size = 0.4 * s, life = 0.3, spread = 60, dir = fwd(), emission = 1 })
		end)
	elseif kind == "StrikeL" then -- Captain's shield bash: a burst of stars off the shield
		later(0.13, function()
			local p = prop(m, "ShieldStar") or hand(m, false)
			if not p then return end
			Vfx.burst(p, { tex = TEX.star, color = COL.Star, n = 10, speed = NumberRange.new(10, 20), size = 0.8, life = 0.4, spread = 50, dir = fwd(), emission = 1 })
			Vfx.ring(p, fwd(), 3, COL.Captain, 0.25)
		end)
	elseif kind == "Slam" then
		later(0.27, function()
			local g = feet() + fwd() * 2.5 * s
			if hero == "Thor" then -- Bifrost: a rainbow column + gold ring
				for i, c in RAINBOW do
					local col2 = Instance.new("Part")
					bare(col2)
					col2.Shape, col2.Material, col2.Color, col2.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, c, 0.15
					col2.Size = Vector3.new(60, (7 - i) * 0.9 + 1.5, (7 - i) * 0.9 + 1.5) * s
					col2.CFrame = CFrame.new(g + Vector3.new(0, 30 * s, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					col2.Parent = fx()
					TweenService:Create(col2, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
					Debris:AddItem(col2, 0.7)
				end
				Vfx.ring(g, Vector3.yAxis, 16 * s, COL.ThorGold, 0.5)
			else
				Vfx.ring(g, Vector3.yAxis, 12 * s, col, 0.45)
				Vfx.flash(g, col, 3 * s, 0.2)
			end
			Vfx.dust(g, s, 16)
			Vfx.debris(g, C(120, 116, 130), 10, s)
		end)
	elseif kind == "Clap" then
		later(0.2, function()
			local p = root.Position + fwd() * 2.5 * s + Vector3.new(0, 0.6 * s, 0)
			Vfx.flash(p, C(240, 255, 235), 2 * s, 0.18)
			Vfx.ring(p, fwd(), 9 * s, col, 0.35)
			Vfx.burst(p, { tex = TEX.puff, color = COL.Dust, n = 10, speed = NumberRange.new(20 * s, 34 * s), size = 2 * s, life = 0.6, spread = 30, dir = fwd(), drag = 4, emission = 0.1 })
		end)
	elseif kind == "Shoot" then
		later(0.04, function()
			local p = hand(m, true)
			if not p then return end
			if hero == "Iron" then
				Vfx.flash(p, COL.Iron, 1.2 * s, 0.14)
				Vfx.ring(p, fwd(), 1.6 * s, COL.Iron, 0.18)
			else -- Spider's web shooter
				Vfx.burst(p, { tex = TEX.web, color = COL.Spider, n = 6, speed = NumberRange.new(20, 34), size = 0.6, life = 0.3, spread = 15, dir = fwd(), emission = 0.3 })
			end
		end)
	elseif kind == "Raise" then
		if hero == "Thor" then -- lightning from the sky into the raised hammer
			later(0.24, function()
				local p = prop(m, "HammerHead") or hand(m, true)
				if not p then return end
				Vfx.bolt(p + Vector3.new(math.random() * 6 - 3, 45, math.random() * 6 - 3), p, COL.Thor, 0.35 * s, 0.35)
				Vfx.flash(p, COL.Star, 2 * s, 0.25)
				Vfx.burst(p, { tex = TEX.spark, color = COL.ThorGold, n = 14, speed = NumberRange.new(12, 24), size = 0.4, life = 0.4, emission = 1 })
			end)
		else -- Captain's rally: stars rise, a blue ring spreads
			later(0.22, function()
				local p = hand(m, true)
				if p then Vfx.burst(p, { tex = TEX.star, color = COL.Star, n = 14, speed = NumberRange.new(8, 16), size = 0.9, life = 0.9, spread = 40, accel = Vector3.new(0, 6, 0), emission = 1 }) end
				Vfx.ring(feet(), Vector3.yAxis, 14, COL.Captain, 0.6)
			end)
		end
	elseif kind == "Flex" then -- ultimates
		later(0.3, function()
			Vfx.ring(feet(), Vector3.yAxis, 14 * s, col, 0.55)
			Vfx.flash(root.Position, col, 3 * s, 0.25)
			Vfx.burst(root.Position, { tex = TEX.sparkle, color = col, n = 24, speed = NumberRange.new(10 * s, 20 * s), size = 0.8 * s, life = 0.8, spread = 180, accel = Vector3.new(0, 8, 0), emission = 1 })
			if hero == "Hulk" then Vfx.dust(feet(), s, 18) end
		end)
	elseif kind == "Cast" then -- Doom's chains leave both hands
		later(0.2, function()
			for _, right in { true, false } do
				local p = hand(m, right)
				if p then
					Vfx.flash(p, COL.Doom, 1.2 * s, 0.18)
					Vfx.burst(p, { tex = TEX.sparkle, color = COL.Doom, n = 10, speed = NumberRange.new(10, 22), size = 0.6 * s, life = 0.45, spread = 40, dir = fwd(), emission = 1 })
				end
			end
		end)
	elseif kind == "Blast" then -- gathering glow in the raised hands (CombatFx draws the blast itself on BlastSeq)
		later(0.12, function()
			for _, right in { true, false } do
				local p = hand(m, right)
				if p then Vfx.flash(p, COL.Doom, 1.6 * s, 0.25) end
			end
		end)
	elseif kind == "Throw" or kind == "Thrust" then
		later(if kind == "Throw" then 0.23 else 0.17, function()
			local p = if kind == "Throw" then hand(m, true) else root.Position + fwd() * 2 * s
			if p then Vfx.burst(p, { tex = TEX.sparkle, color = col, n = 8, speed = NumberRange.new(12, 22), size = 0.6 * s, life = 0.35, spread = 40, dir = fwd(), emission = 1 }) end
		end)
	end
end

-- ---- server effect parts -----------------------------------------------------------------------------------------------

local function decorate(inst: Instance)
	local kind = inst:GetAttribute("Fx")
	if type(kind) ~= "string" then return end
	if inst:IsA("Explosion") then
		local c = inst:GetAttribute("FxColor")
		Vfx.boom(inst.Position, if typeof(c) == "Color3" then c else COL.Soldier, inst.BlastRadius)
		return
	end
	if not inst:IsA("BasePart") then return end
	local part = inst :: BasePart
	if kind == "CapShield" or kind == "ThorHammer" or kind == "Grenade" then
		-- the flying server part is drawn as the Blender prop (local transparency only)
		part.LocalTransparencyModifier = 1
		local name = if kind == "CapShield" then "Shield" elseif kind == "ThorHammer" then "Hammer" else "Grenade"
		local at = if kind == "CapShield" then CFrame.Angles(0, math.pi / 2, 0) elseif kind == "ThorHammer" then CFrame.Angles(-math.pi / 2, 0, 0) else CFrame.identity
		local model = Instance.new("Model")
		model.Name = "FxProp"
		Props.attach(name, part, at, 1, model)
		for _, p in model:GetChildren() do if p:IsA("BasePart") then p.Anchored = false end end
		model.Parent = part
		if kind == "CapShield" then
			Vfx.trail(part, COL.Captain, 1.6, 0.25)
		elseif kind == "ThorHammer" then
			Vfx.trail(part, COL.Thor, 1.2, 0.3)
			local e = emitter({ tex = TEX.spark, color = COL.Thor, n = 0, speed = NumberRange.new(4, 10), size = 0.4, life = 0.3, emission = 1 })
			e.Rate, e.Enabled, e.Parent = 40, true, part
		else -- grenade: a sputtering fuse
			local e = emitter({ tex = TEX.spark, color = COL.Soldier, n = 0, speed = NumberRange.new(3, 7), size = 0.25, life = 0.25, emission = 1 })
			e.Rate, e.Enabled, e.Parent = 30, true, part
		end
	elseif kind == "Missile" then
		local e = emitter({ tex = TEX.smoke, color = C(225, 225, 230), n = 0, speed = NumberRange.new(0.5, 2), size = 1.2, life = 0.7, emission = 0.1, rot = 40 })
		e.Rate, e.Enabled, e.Parent = 45, true, part
		local f = emitter({ tex = TEX.flame, color = COL.IronFire, n = 0, speed = NumberRange.new(1, 3), size = 0.8, life = 0.15, emission = 1 })
		f.Rate, f.Enabled, f.Parent = 40, true, part
	elseif kind == "Web" then
		Vfx.trail(part, COL.Spider, 0.6, 0.3)
		Vfx.burst(part.Position, { tex = TEX.web, color = COL.Spider, n = 4, speed = NumberRange.new(2, 6), size = 2.5, life = 0.5, emission = 0.3 })
	elseif kind == "Boulder" then
		local e = emitter({ tex = TEX.puff, color = COL.Dust, n = 0, speed = NumberRange.new(0.5, 2), size = 1.8, life = 0.6, emission = 0.1, rot = 40 })
		e.Rate, e.Enabled, e.Parent = 25, true, part
	elseif kind == "Bolt" then
		Vfx.burst(part.Position - Vector3.new(0, part.Size.Y / 2, 0), { tex = TEX.spark, color = COL.ThorGold, n = 10, speed = NumberRange.new(14, 26), size = 0.45, life = 0.35, spread = 70, emission = 1 })
	elseif kind == "Dust" then
		Vfx.dust(part.Position, math.clamp(part.Size.Magnitude / 12, 0.6, 2), 14)
	elseif kind == "Swing" then
		Vfx.burst(part.Position, { tex = TEX.sparkle, color = COL.Star, n = 5, speed = NumberRange.new(6, 12), size = 0.6, life = 0.25, emission = 1 })
	end
end

-- ---- character states ----------------------------------------------------------------------------------------------------

type State = { jets: { ParticleEmitter }?, jetKind: string?, aura: ParticleEmitter?, auraKind: string?, light: Highlight?, bubble: Part?,
	heal: ParticleEmitter?, nextStep: number, nextBolt: number }
local states: { [Model]: State } = {}
local downParams = RaycastParams.new()
downParams.FilterType = Enum.RaycastFilterType.Exclude

-- other clients' humanoids do not update FloorMaterial here: ask the world instead
local function onGround(m: Model, root: BasePart, s: number): boolean
	downParams.FilterDescendantsInstances = { m, fx() }
	return workspace:Raycast(root.Position, Vector3.new(0, -3.6 * s, 0), downParams) ~= nil
end

local function jetOn(m: Model, st: State, kind: string?)
	if st.jetKind == kind then return end
	if st.jets then for _, e in st.jets do if e.Parent then e.Parent:Destroy() end end end
	st.jets, st.jetKind = nil, kind
	if not kind then return end
	local s = m:GetScale()
	local col = if kind == "Iron" then COL.Iron else COL.Doom
	local hot = if kind == "Iron" then COL.IronFire else COL.DoomCore
	local list = {}
	for _, limb in { "Right Leg", "Left Leg" } do
		local leg = m:FindFirstChild(limb) :: BasePart?
		if not leg then continue end
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(0, -leg.Size.Y / 2, 0)
		a.Parent = leg
		local e = emitter({ tex = TEX.flame, color = col, n = 0, speed = NumberRange.new(8 * s, 14 * s), size = (if kind == "Bot" then 0.5 else 0.9) * s, life = 0.22, spread = 8, emission = 1, rot = 30 })
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Color = ColorSequence.new(hot, col)
		e.Rate, e.Enabled, e.Parent = 60, true, a
		table.insert(list, e)
	end
	st.jets = list
end

local function auraOn(m: Model, st: State, kind: string?, color: Color3?)
	if st.auraKind == kind then return end
	if st.aura then st.aura:Destroy() end
	if st.light then st.light:Destroy() end
	st.aura, st.light, st.auraKind = nil, nil, kind
	local torso = m:FindFirstChild("Torso") :: BasePart?
	if not (kind and color and torso) then return end
	local s = m:GetScale()
	local e = emitter({ tex = if kind == "Rally" or kind == "Peak" then TEX.star else TEX.sparkle, color = color, n = 0, speed = NumberRange.new(2 * s, 5 * s), size = 0.7 * s, life = 1, spread = 180, accel = Vector3.new(0, 7 * s, 0), emission = 1, rot = 90 })
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.Rate, e.Enabled, e.Parent = 18, true, torso
	local h = Instance.new("Highlight")
	h.FillTransparency, h.OutlineTransparency, h.OutlineColor, h.FillColor = 0.88, 0.2, color, color
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = m
	st.aura, st.light = e, h
end

local function stateFx(m: Model, st: State, now: number, clock: number)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	local alive = hum.Health > 0 and m:GetAttribute("Limp") == nil
	local hero = m:GetAttribute("Hero")
	local s = m:GetScale()
	local function until_(name: string): boolean return ((m:GetAttribute(name) :: number?) or 0) > now end
	-- flight jets
	local mode = m:GetAttribute("Mode")
	local jet: string? = nil
	if alive then
		if mode == "Flight" or mode == "Overdrive" then jet = "Doom"
		elseif hero == "Iron" and m:GetAttribute("Flying") then jet = "Iron"
		elseif CollectionService:HasTag(m, "BotUnit") and not onGround(m, root, s) then jet = "Bot" end
	end
	jetOn(m, st, jet)
	-- auras (one at a time, strongest first)
	local aura, ac = nil, nil
	if alive then
		if until_("OverloadUntil") then aura, ac = "Overload", COL.Doom
		elseif until_("WorldUntil") then aura, ac = "World", COL.Hulk
		elseif until_("StormUntil") then aura, ac = "Storm", COL.Thor
		elseif until_("PeakUntil") then aura, ac = "Peak", COL.CapRed
		elseif until_("RallyUntil") then aura, ac = "Rally", COL.Captain
		elseif until_("MaxUntil") then aura, ac = "Max", COL.SpiderRed end
	end
	auraOn(m, st, aura, ac)
	if aura == "Storm" and clock > st.nextBolt then -- arcs crackling around Thor
		st.nextBolt = clock + 0.25 + math.random() * 0.3
		local a = root.Position + Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 6 * s
		Vfx.bolt(a, a + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 7 * s, COL.Thor, 0.12 * s, 0.15)
	end
	-- Doom's energy shield: a green force bubble while it is up
	local shield = alive and m:GetAttribute("ShieldOn") == true
	if shield and not st.bubble then
		local b = Instance.new("Part")
		bare(b)
		b.Shape, b.Material, b.Color, b.Transparency = Enum.PartType.Ball, Enum.Material.ForceField, COL.Doom, 0.15
		b.Size = Vector3.one * 7.5 * s
		b.Parent = fx()
		st.bubble = b
		Vfx.flash(root.Position, COL.Doom, 4 * s, 0.25)
	elseif not shield and st.bubble then
		Vfx.burst(st.bubble.Position, { tex = TEX.square, color = COL.Doom, n = 16, speed = NumberRange.new(14 * s, 26 * s), size = 0.6 * s, life = 0.6, spread = 180, emission = 1, accel = Vector3.new(0, -30, 0) })
		st.bubble:Destroy()
		st.bubble = nil
	end
	if st.bubble then st.bubble.CFrame = root.CFrame * CFrame.Angles(0, clock * 0.8, 0) end
	-- heal / revive channel: rising sparkles on the body
	local healing = alive and (((m:GetAttribute("HealProgress") :: number?) or 0) > 0 or ((m:GetAttribute("ReviveProgress") :: number?) or 0) > 0)
	if healing and not st.heal then
		local torso = m:FindFirstChild("Torso")
		if torso then
			local e = emitter({ tex = TEX.sparkle, color = if ((m:GetAttribute("HealProgress") :: number?) or 0) > 0 then COL.Heal else COL.Revive, n = 0, speed = NumberRange.new(2, 4), size = 0.6, life = 0.9, spread = 180, accel = Vector3.new(0, 5, 0), emission = 1 })
			e.Rate, e.Enabled, e.Parent = 14, true, torso
			st.heal = e
		end
	elseif not healing and st.heal then
		st.heal:Destroy()
		st.heal = nil
	end
	-- dust: slides leave a trail, heavy bodies (Doom, Hulk) kick it up at each step
	if alive and clock > st.nextStep and onGround(m, root, s) then
		local v = root.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z).Magnitude
		local feet = root.Position - Vector3.new(0, 2.9 * s, 0)
		if until_("SlideUntil") then
			st.nextStep = clock + 0.06
			Vfx.burst(feet, { tex = TEX.puff, color = COL.Dust, n = 1, speed = NumberRange.new(1, 3), size = 1.6, life = 0.7, spread = 60, emission = 0.1, rot = 40 })
		elseif flat > 10 * s and (m:GetAttribute("Team") == "Doom" and not CollectionService:HasTag(m, "BotUnit") or hero == "Hulk") then
			st.nextStep = clock + 0.28
			Vfx.burst(feet, { tex = TEX.puff, color = COL.Dust, n = 2, speed = NumberRange.new(2, 5), size = 1.6 * s, life = 0.6, spread = 70, emission = 0.1, rot = 40 })
		end
	end
end

local function clearState(m: Model)
	local st = states[m]
	if not st then return end
	jetOn(m, st, nil)
	auraOn(m, st, nil)
	if st.bubble then st.bubble:Destroy() end
	if st.heal then st.heal:Destroy() end
	states[m] = nil
end

function Vfx.Start()
	workspace.ChildAdded:Connect(decorate)
	local TAGS = { "SurvivorUnit", "DoomUnit", "BotUnit" }
	local seen: { [Model]: boolean } = {}
	RunService.RenderStepped:Connect(function()
		local now, clock = workspace:GetServerTimeNow(), os.clock()
		local cam = workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		table.clear(seen)
		local function consider(m: Model?)
			if not m or seen[m] or not m.Parent then return end
			seen[m] = true
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root or (root.Position - camPos).Magnitude > 400 then clearState(m); return end
			local st = states[m]
			if not st then
				st = { nextStep = 0, nextBolt = 0 }
				states[m] = st
				m.Destroying:Once(function() clearState(m) end)
			end
			stateFx(m, st :: State, now, clock)
		end
		for _, p in Players:GetPlayers() do consider(p.Character) end
		for _, tag in TAGS do for _, m in CollectionService:GetTagged(tag) do if m:IsA("Model") then consider(m) end end end
		for m in states do if not seen[m] then clearState(m) end end
	end)
end

return Vfx
