--!strict
-- R6 character animation (client only, every character near the camera; nothing replicates).
-- The motion is authored in Blender on the Blocky Rig (art/doom_anims.blend, art/tools/clips_*.py) and baked into
-- Shared/AnimData, played through Clips: idle per style (Doom, Hulk, everyone else), walk + run in 4 directions blended by
-- the travel direction on one shared phase (the rate follows the speed), jump / fall / land, hover + flight, slide, Downed
-- crawl, the one-shots (punch, hammer strike, shield bash, throws, slams, Doom's Blast / Chains, grenade...) and the held
-- states (laser brace, block, revive / heal kneel, stagger). A "<Style><Clip>" variant wins when it exists (HulkFlex).
-- Code only adds what a keyframe cannot know: flight pitch from the speed, aim pitch on strikes, the head following a
-- laser, the rifle aim + recoil, the web-swing arm, and foot IK (each foot meets its own ground: the hips drop for the
-- lower foot, the other leg swings up).
-- Runs in PreSimulation, after the default Animate script, and overwrites Motor6D.Transform by weight. Soldiers get a
-- client-side rifle (Shared/Props), and every client draws the other soldiers' tracers + muzzle flash from it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Sfx = require(script.Parent.Sfx)
local HitFx = require(script.Parent.HitFx)
local Clips = require(script.Parent.Clips)
local Vfx = require(script.Parent.Vfx)
local Props = require(script.Parent.Parent.Shared.Props)

local CharacterAnim = {}
local player = Players.LocalPlayer
local rad, abs, clamp, min, max, exp, acos, asin = math.rad, math.abs, math.clamp, math.min, math.max, math.exp, math.acos, math.asin
local X, Y = Vector3.xAxis, Vector3.yAxis
local ID = CFrame.identity
local RANGE = 320 -- studs from the camera; farther bodies keep the default animations
local TAGS = { "SurvivorUnit", "DoomUnit", "BotUnit" }
local JOINTS = { Neck = "Torso", ["Right Shoulder"] = "Torso", ["Left Shoulder"] = "Torso", ["Right Hip"] = "Torso", ["Left Hip"] = "Torso", RootJoint = "HumanoidRootPart" }
local JN = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local UPPER = { Neck = true, ["Right Shoulder"] = true, ["Left Shoulder"] = true }
local LOWER = { RootJoint = true, ["Right Hip"] = true, ["Left Hip"] = true }
local SLOTS = { "M", "1", "2", "3", "4", "U" }
-- one-shot per hero ability (Config.Heroes ability order); "M" = M1. Missing = no pose (handled by a state attribute).
local HERO_ACTS: { [string]: { [string]: string } } = {
	Captain = { M = "StrikeL", ["2"] = "Throw", ["3"] = "Thrust", ["4"] = "Raise", U = "Flex" },
	Spider = { M = "Punch", ["2"] = "Shoot", ["3"] = "Throw", ["4"] = "Thrust", U = "Flex" },
	Hulk = { M = "Punch", ["1"] = "Slam", ["2"] = "Slam", ["3"] = "Clap", ["4"] = "Throw", U = "Flex" },
	Thor = { M = "Strike", ["1"] = "Throw", ["3"] = "Raise", ["4"] = "Flex", U = "Slam" },
	Iron = { M = "Shoot", ["2"] = "Flex", U = "Flex" },
}
local DOOM_ACTS = { Punch = "Punch", Blast = "Blast", Chains = "Cast" }
-- act kind -> Blender clip. Punch alternates arms (the clip is mirrored for the left), Strike = Thor's hammer (right),
-- StrikeL = Captain's shield bash (left).
local ACT_CLIP = { Strike = "Strike", StrikeL = "ShieldBash", Punch = "Punch", Throw = "Throw", Thrust = "Thrust", Raise = "Raise", Flex = "Flex", Slam = "Slam", Clap = "Clap", Shoot = "Shoot", Cast = "Cast", Blast = "Blast", Grenade = "Grenade" }
local AIMED = { Strike = true, StrikeL = true, Punch = true, Throw = true, Thrust = true, Shoot = true, Cast = true, Blast = true, Grenade = true }
local ACT_SFX = { Strike = "Swing", StrikeL = "Swing", Punch = "Swing", Throw = "Swing", Thrust = "Swing", Cast = "Chains", Slam = "Slam", Clap = "Slam", Blast = "Blast", Shoot = "Zap", Grenade = "Swing" }
local DIRS = { "F", "B", "R", "L" }
-- foot IK: hip pivot (torso space) and the leg centre's offset from it (leg hanging straight), R6 sizes
local HIPS = { ["Right Hip"] = { Vector3.new(1, -1, 0), Vector3.new(-0.5, -1, 0) }, ["Left Hip"] = { Vector3.new(-1, -1, 0), Vector3.new(0.5, -1, 0) } }

type Pose = { [string]: CFrame }
type Rig = {
	model: Model, hum: Humanoid, root: BasePart, torso: BasePart, j: { [string]: Motor6D }, rot0: { [string]: CFrame },
	inv: { [string]: CFrame }, last: { [string]: CFrame }, legLen: number, phase: number, crawlPh: number, w: number,
	air: number, airT: number, fly: number, crawl: number, slide: number, hold: number, holdClip: number,
	holdName: string?, lean: Vector3, dir: Vector3, seq: { [string]: any }, actAt: number, actKind: string, actSide: number,
	act: Clips.Clip?, landAt: number, shotAt: number, gun: Model?, muzzle: Attachment?, kit: Model?, exclude: { Instance },
	pose: Pose, idleOff: number, ikW: number, ikDrop: number, ikR: number, ikL: number, wallW: number,
	wall: { plant: { [string]: Vector3 }, from: { [string]: Vector3 }, to: { [string]: Vector3 }, stepT: { [string]: number }, turn: number, phase: number, body: Pose },
}

local rigs: { [Model]: Rig } = {}
local bad: { [Model]: boolean } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local function axisAngle(axis: Vector3, a: number): CFrame
	if a == 0 or axis.Magnitude < 1e-4 then return ID end
	return CFrame.fromAxisAngle(axis.Unit, a)
end

-- Rotation that turns a limb hanging straight down (-Y) to point along `dir` (body space).
local function point(dir: Vector3): CFrame
	if dir.Magnitude < 1e-4 then return ID end
	local d = dir.Unit
	local dot = clamp(-d.Y, -1, 1)
	if dot > 0.9999 then return ID end
	if dot < -0.9999 then return CFrame.fromAxisAngle(X, math.pi) end
	return CFrame.fromAxisAngle((-Y):Cross(d).Unit, acos(dot))
end

-- Head rotation that turns the face (-Z) toward `dir`, limited so the neck never snaps around.
local function look(dir: Vector3, limit: number): CFrame
	if dir.Magnitude < 1e-4 then return ID end
	local full = CFrame.lookAt(Vector3.zero, dir.Unit)
	local ang = acos(clamp(-dir.Unit.Z, -1, 1))
	return if ang > limit then ID:Lerp(full, limit / ang) else full
end

-- 0 -> 1 over the first 0.06 s, back to 0 over the last 0.15 s of a one-shot of length `len`
local function env(t: number, len: number): number
	if t < 0 or t >= len then return 0 end
	return min(1, t / 0.06, (len - t) / 0.15)
end

local function clipOf(style: string, name: string): Clips.Clip?
	return (if style ~= "" then Clips.get(style .. name) else nil) or Clips.get(name)
end

-- Blends clip `c` at time t into pose `out` by weight w; positions scale with the body. mask = only those joints.
local function blend(out: Pose, c: Clips.Clip?, t: number, w: number, s: number, mirror: boolean?, mask: { [string]: boolean }?)
	if not c or w <= 0.002 then return end
	for _, j in JN do
		if mask and not mask[j] then continue end
		local cf = Clips.pose(c, j, t, mirror)
		if s ~= 1 then cf = cf.Rotation + cf.Position * s end
		out[j] = if w >= 0.998 then cf else out[j]:Lerp(cf, w)
	end
end

-- ---- client-side rifle + other soldiers' shots ------------------------------------------------------------------------

-- the Blender rifle (Shared/Props "Rifle") lies along the arm, barrel = arm -Y, sights on the arm front: in the aim pose
-- the arm points at the target, so does the barrel
local RIFLE_AT = CFrame.new(0, -1.0, -0.45) * CFrame.Angles(math.rad(-90), 0, 0)
local function makeGun(r: Rig)
	local arm = r.model:FindFirstChild("Right Arm") :: BasePart?
	if not arm then return end
	local s = r.model:GetScale()
	local gun = Instance.new("Model")
	gun.Name = "RifleFx"
	local parts = Props.attach("Rifle", arm, RIFLE_AT, s, gun, "Rifle")
	local tip = parts.Muzzle
	if not tip then return end
	local muzzle = Instance.new("Attachment") -- the muzzle cylinder runs along its X; -X points down the barrel
	muzzle.Name, muzzle.Position, muzzle.Parent = "Muzzle", Vector3.new(-tip.Size.X / 2 - 0.05 * s, 0, 0), tip
	gun.Parent = r.model
	r.gun, r.muzzle = gun, muzzle
end

local function flashAt(pos: Vector3, to: Vector3)
	local len = (to - pos).Magnitude
	local t = Instance.new("Part")
	t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false
	t.Material, t.Color, t.Size = Enum.Material.Neon, Color3.fromRGB(255, 220, 120), Vector3.new(0.1, 0.1, len)
	t.CFrame = CFrame.lookAt(pos, to) * CFrame.new(0, 0, -len / 2)
	t.Parent = workspace
	Debris:AddItem(t, 0.05)
	local f = Instance.new("Part")
	f.Shape, f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = Enum.PartType.Ball, true, false, false, false, false
	f.Material, f.Color, f.Size, f.Position = Enum.Material.Neon, Color3.fromRGB(255, 200, 90), Vector3.one * 0.7, pos
	f.Parent = workspace
	Debris:AddItem(f, 0.05)
end

-- Muzzle of a soldier's client rifle (CombatController draws the local player's own tracer from here).
function CharacterAnim.muzzle(ch: Model?): Vector3?
	local r = ch and rigs[ch]
	return if r and r.muzzle and r.muzzle.Parent then r.muzzle.WorldPosition else nil
end

-- ---- rig bookkeeping -------------------------------------------------------------------------------------------------

local function rigOf(m: Model): Rig?
	local r = rigs[m]
	if r or bad[m] then return r end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local torso = m:FindFirstChild("Torso") :: BasePart?
	if hum and hum.RigType ~= Enum.HumanoidRigType.R6 then bad[m] = true; return nil end
	if not (hum and root and torso) then return nil end -- still loading: try again next frame
	local j, rot0, inv = {}, {}, {}
	for name, parentName in JOINTS do
		local mot = (if parentName == "Torso" then torso else root):FindFirstChild(name)
		if not (mot and mot:IsA("Motor6D")) then return nil end
		j[name], rot0[name], inv[name] = mot, mot.C0.Rotation, mot.C0.Rotation:Inverse()
	end
	local leg = j["Right Hip"].Part1
	local nr: Rig = {
		model = m, hum = hum, root = root, torso = torso, j = j, rot0 = rot0, inv = inv, last = {},
		legLen = if leg then leg.Size.Y else 2, phase = 0, crawlPh = 0, w = 0, air = 0, airT = 0, fly = 0, crawl = 0, slide = 0,
		hold = 0, holdClip = 0, holdName = nil, lean = Vector3.zero, dir = -Vector3.zAxis, seq = {}, actAt = -10, actKind = "",
		actSide = 1, act = nil, landAt = -10, shotAt = -10, gun = nil, muzzle = nil, kit = nil, exclude = { m }, pose = {},
		idleOff = math.random() * 3, ikW = 0, ikDrop = 0, ikR = 0, ikL = 0, wallW = 0,
		wall = { plant = {}, from = {}, to = {}, stepT = {}, turn = 1, phase = 0, body = {} },
	}
	for _, k in { "ActSeq", "ShotSeq", "CdM", "Cd1", "Cd2", "Cd3", "Cd4", "CdU", "Charges" } do nr.seq[k] = m:GetAttribute(k) end -- no pose for old values
	rigs[m] = nr
	m.Destroying:Once(function() rigs[m] = nil end)
	return nr
end

-- Writes one joint: `pose` is a rotation (and offset) in the parent part's space about the C0 pivot, blended over whatever
-- the Animator wrote this frame. A joint no track animates still holds our last value, so it is treated as rest.
local function write(r: Rig, name: string, pose: CFrame, weight: number)
	local mot = r.j[name]
	local cur = mot.Transform
	local ours = r.last[name] == cur
	if weight <= 0.002 then
		if ours and cur ~= ID then mot.Transform = ID; r.last[name] = ID end -- hand the joint back cleanly
		return
	end
	local out = (if ours then ID else cur):Lerp(r.inv[name] * pose * r.rot0[name], min(weight, 1))
	mot.Transform = out
	r.last[name] = out
end

local function startAct(r: Rig, kind: string, clock: number, style: string)
	local name = ACT_CLIP[kind]
	local c = name and clipOf(style, name)
	if not c then return end
	r.act, r.actKind, r.actAt = c, kind, clock
	if kind == "Punch" then r.actSide = -r.actSide end
	local snd = ACT_SFX[kind]
	if snd then Sfx.play(snd, r.root) end
	if kind == "Blast" or kind == "Slam" then Sfx.play("Debris", r.root.Position) end
	Vfx.act(kind, r.model, r.model:GetAttribute("Hero") :: string?, style, kind == "Punch" and r.actSide < 0)
end

-- ---- walk / run ------------------------------------------------------------------------------------------------------

local walkC: { [string]: Clips.Clip? }, runC: { [string]: Clips.Clip? } = {}, {}
for _, d in DIRS do walkC[d], runC[d] = Clips.get("Walk" .. d), Clips.get("Run" .. d) end

-- The four direction clips on one phase, weighted by the travel direction (x right, z back), walk -> run by runW.
-- Returns the stride (studs per cycle at the blend) so the caller can advance the phase.
local function locomotion(out: Pose, r: Rig, runW: number, s: number, weight: number): number
	local d = r.dir
	local ws = { max(-d.Z, 0), max(d.Z, 0), max(d.X, 0), max(-d.X, 0) }
	local sum = ws[1] + ws[2] + ws[3] + ws[4]
	if sum < 1e-3 then return 9 end
	local stride = 0
	for i, dn in DIRS do
		local wc, rc = walkC[dn], runC[dn]
		stride += ws[i] / sum * ((if wc then wc.stride or 4 else 4) * (1 - runW) + (if rc then rc.stride or 9 else 9) * runW)
	end
	if weight <= 0.002 then return stride end
	for _, j in JN do
		local acc, accW = ID, 0
		for i, dn in DIRS do
			local w = ws[i] / sum
			if w < 0.02 then continue end
			local wc, rc = walkC[dn], runC[dn]
			local p = if wc then Clips.pose(wc, j, r.phase * wc.len) else ID
			if rc and runW > 0.002 then p = p:Lerp(Clips.pose(rc, j, r.phase * rc.len), runW) end
			accW += w
			acc = if accW == w then p else acc:Lerp(p, w / accW)
		end
		if s ~= 1 then acc = acc.Rotation + acc.Position * s end
		out[j] = out[j]:Lerp(acc, weight)
	end
	return stride
end

-- ---- foot IK ---------------------------------------------------------------------------------------------------------

-- Rigid R6 legs: each foot is moved to meet its OWN ground relative to the floor under the body (so on flat ground the
-- authored motion is untouched). The hips drop for the lower foot (capped), the other leg swings about the hip to lift
-- its foot by what it would otherwise sink.
local function footIK(r: Rig, P: Pose, s: number, floorY: number, k: number)
	local torsoCF = r.root.CFrame * P.RootJoint
	local need: { [string]: number } = {}
	local info: { [string]: { pivot: Vector3, foot: Vector3 } } = {}
	local lowest = 0
	for name, h in HIPS do
		local pivot = torsoCF * CFrame.new(h[1] * s)
		local foot = (pivot * P[name] * CFrame.new(h[2] * s)) * Vector3.new(0, -s, 0)
		local hit = workspace:Raycast(foot + Vector3.new(0, 1.8 * s, 0), Vector3.new(0, -3.8 * s, 0), params)
		local n = if hit then clamp(hit.Position.Y - floorY, -1.2 * s, 1.6 * s) else 0
		need[name], info[name] = n, { pivot = pivot.Position, foot = foot }
		lowest = min(lowest, n)
	end
	r.ikDrop += (-lowest * r.ikW - r.ikDrop) * k
	P.RootJoint = CFrame.new(0, -r.ikDrop, 0) * P.RootJoint
	for name, f in info do
		local raise = (need[name] * r.ikW + r.ikDrop) -- this foot sinks by `raise` unless the leg swings up
		local v = f.pivot.Y - f.foot.Y
		local len = (f.foot - f.pivot).Magnitude
		local delta = 0
		if raise > 0.01 and len > 0.1 then
			delta = acos(clamp((v - raise) / len, 0.15, 1)) - acos(clamp(v / len, 0.15, 1))
			local fwd = torsoCF:VectorToObjectSpace(f.foot - f.pivot).Z <= 0.05 * s -- foot in front: swing further forward
			delta = if fwd then delta else -delta
		end
		local key = if name == "Right Hip" then "ikR" else "ikL"
		local cur = (r :: any)[key] :: number
		cur += (delta - cur) * k
		;(r :: any)[key] = cur
		P[name] = axisAngle(X, cur) * P[name]
	end
end

-- ---- Spider's prone wall crawl ---------------------------------------------------------------------------------------

-- Cling (owning client) turns the HumanoidRootPart so the chest faces the wall (-Z) and the head points along the walk;
-- every client sees that orientation, so every client poses it: WallIdle / WallCrawl clips for the body, and each limb
-- aims at a point planted on the wall (rigid R6 limbs: aiming IS the IK). When the body has moved too far from its
-- planted point a limb steps, in diagonal pairs (right arm + left leg, then left arm + right leg), arcing off the wall and
-- landing ahead of where the body is going.
-- { joint, pivot (torso space), hand / foot offset from the pivot (limb hanging), diagonal pair }
local WALL_LIMBS = {
	{ "Right Shoulder", Vector3.new(1, 0.5, 0), Vector3.new(0.5, -1.5, 0), 1 },
	{ "Left Hip", Vector3.new(-1, -1, 0), Vector3.new(0.5, -2, 0), 1 },
	{ "Left Shoulder", Vector3.new(-1, 0.5, 0), Vector3.new(-0.5, -1.5, 0), 2 },
	{ "Right Hip", Vector3.new(1, -1, 0), Vector3.new(-0.5, -2, 0), 2 },
}
local STEP_TIME, STEP_DIST, STEP_LEAD, STEP_LIFT = 0.16, 0.9, 0.18, 0.6

local function fromTo(a: Vector3, b: Vector3): CFrame
	local d = clamp(a:Dot(b), -1, 1)
	if d > 0.9999 then return ID end
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-4 then return CFrame.fromAxisAngle(Vector3.zAxis, math.pi) end
	return CFrame.fromAxisAngle(axis.Unit, acos(d))
end

local function wallPose(r: Rig, P: Pose, s: number, speed: number, clock: number, dt: number)
	local W = r.wall
	local moving = clamp(speed / (4 * s), 0, 1)
	W.phase = (W.phase + dt * speed / (4 * s)) % 1
	local body: Pose = W.body
	for _, j in JN do body[j] = ID end
	blend(body, Clips.get("WallIdle"), clock, 1, s)
	local crawl = Clips.get("WallCrawl")
	if crawl then blend(body, crawl, W.phase * crawl.len, moving, s) end
	local torsoCF = r.root.CFrame * body.RootJoint
	local n = r.root.CFrame.ZVector -- away from the wall
	local vel = r.root.AssemblyLinearVelocity
	local lead = (vel - n * vel:Dot(n)) * STEP_LEAD
	local want: { [string]: Vector3 } = {}
	local busy = false
	for _, L in WALL_LIMBS do
		local j = L[1]
		want[j] = torsoCF * (L[2] * s + body[j] * (L[3] * s)) + lead
		if not W.plant[j] then W.plant[j] = want[j] end
		if W.stepT[j] then busy = true end
	end
	-- the pair whose turn it is steps together once one of its limbs lags; an overstretched limb steps anyway
	local limit = if moving > 0.1 then STEP_DIST * s else 0.25 * s
	if not busy then
		local due = false
		for _, L in WALL_LIMBS do
			if L[4] == W.turn and (W.plant[L[1]] - want[L[1]]).Magnitude > limit then due = true end
		end
		if due then
			for _, L in WALL_LIMBS do
				if L[4] == W.turn then W.from[L[1]], W.to[L[1]], W.stepT[L[1]] = W.plant[L[1]], want[L[1]] + lead, clock end
			end
			W.turn = 3 - W.turn
		end
	end
	for _, L in WALL_LIMBS do
		local j = L[1]
		if not W.stepT[j] and (W.plant[j] - want[j]).Magnitude > 2.4 * STEP_DIST * s then
			W.from[j], W.to[j], W.stepT[j] = W.plant[j], want[j] + lead, clock
		end
		local target = W.plant[j]
		local lift = 0
		local st = W.stepT[j]
		if st then
			local u = (clock - st) / STEP_TIME
			if u >= 1 then
				W.plant[j], W.stepT[j] = W.to[j], nil
				target = W.to[j]
			else
				target = W.from[j]:Lerp(W.to[j], u * u * (3 - 2 * u))
				lift = math.sin(math.pi * u) * STEP_LIFT * s
			end
		end
		local loc = torsoCF:PointToObjectSpace(target)
		local d = Vector3.new(loc.X, loc.Y, lift) - L[2] * s -- planted points stay in the body plane; a stepping limb arcs off the wall
		if d.Magnitude > 1e-3 then body[j] = fromTo(L[3].Unit, d.Unit) end
	end
	for _, j in JN do P[j] = P[j]:Lerp(body[j], r.wallW) end
end

-- ---- per-frame pose --------------------------------------------------------------------------------------------------

local function update(r: Rig, dt: number, now: number, clock: number, isLocal: boolean)
	local m, hum, root = r.model, r.hum, r.root
	local st = hum:GetState()
	local skip = hum.Health <= 0 or m:GetAttribute("Limp") ~= nil
		or st == Enum.HumanoidStateType.Climbing or st == Enum.HumanoidStateType.Seated
	local s = m:GetScale()
	local hero = m:GetAttribute("Hero")
	local team = m:GetAttribute("Team")
	local style = if team == "Doom" or team == "Bot" then "Doom" elseif hero == "Hulk" then "Hulk" else "" -- Doombots move like Doom

	-- rifle (visual) for Soldiers that still carry their kit
	local healing = ((m:GetAttribute("HealProgress") :: number?) or 0) > 0
	local wantGun = not skip and team == "Survivor" and m:GetAttribute("Ammo") ~= nil and hero == nil and m:GetAttribute("Downed") == nil and not healing
	if wantGun and not (r.gun and r.gun.Parent) then makeGun(r) elseif not wantGun and r.gun then r.gun:Destroy(); r.gun, r.muzzle = nil, nil end
	-- the medkit in the hand while a Soldier heals (MedicalService channel; the rifle is put away meanwhile)
	local wantKit = not skip and team == "Survivor" and healing
	if wantKit and not (r.kit and r.kit.Parent) then
		local arm = m:FindFirstChild("Right Arm") :: BasePart?
		if arm then
			local k = Instance.new("Model")
			k.Name = "MedkitFx"
			Props.attach("Medkit", arm, CFrame.new(0, -1.0, 0), s, k)
			k.Parent = m
			r.kit = k
		end
	elseif not wantKit and r.kit then
		r.kit:Destroy()
		r.kit = nil
	end
	-- thrown costume props (Costumes: "Shield..." / "Hammer...") vanish from the hand while they fly
	local away = `{m:GetAttribute("ShieldAway") ~= nil}{m:GetAttribute("HammerAway") ~= nil}`
	local costume = m:FindFirstChild("Costume")
	if costume and (away ~= r.seq.away or costume ~= r.seq.costume) then
		r.seq.away, r.seq.costume = away, costume
		for _, p in costume:GetChildren() do
			if p:IsA("BasePart") then
				local hide = (p.Name:sub(1, 6) == "Shield" and m:GetAttribute("ShieldAway") ~= nil) or (p.Name:sub(1, 6) == "Hammer" and m:GetAttribute("HammerAway") ~= nil)
				p.Transparency = if hide then 1 else 0
			end
		end
	end

	-- one-shots: Doom Act, hero cooldowns, a grenade leaving (Charges drop), rifle shots
	local actSeq = m:GetAttribute("ActSeq")
	if actSeq ~= r.seq.ActSeq then
		r.seq.ActSeq = actSeq
		local kind = DOOM_ACTS[(m:GetAttribute("Act") :: string?) or ""]
		if kind then startAct(r, kind, clock, style) end
	end
	for _, slot in SLOTS do
		local key = "Cd" .. slot
		local v = m:GetAttribute(key)
		if v ~= r.seq[key] then
			local prev = r.seq[key]
			r.seq[key] = v
			local acts = if typeof(hero) == "string" then HERO_ACTS[hero] else nil
			local kind = acts and acts[slot]
			if kind and typeof(v) == "number" and (typeof(prev) ~= "number" or v > prev) then startAct(r, kind, clock, style) end
		end
	end
	local charges = m:GetAttribute("Charges")
	if charges ~= r.seq.Charges then
		if typeof(charges) == "number" and typeof(r.seq.Charges) == "number" and charges < r.seq.Charges then startAct(r, "Grenade", clock, style) end
		r.seq.Charges = charges
	end
	local shotSeq = m:GetAttribute("ShotSeq")
	if shotSeq ~= r.seq.ShotSeq then
		r.seq.ShotSeq = shotSeq
		r.shotAt = clock
		local to = m:GetAttribute("ShotTo")
		if not isLocal and typeof(to) == "Vector3" and r.muzzle then
			flashAt(r.muzzle.WorldPosition, to)
			Vfx.muzzle(r.muzzle.WorldPosition, (to - r.muzzle.WorldPosition).Unit)
		end
		if not isLocal then Sfx.play("Shot", root) end -- the local player's own shot plays at once (CombatController)
	end
	-- hits taken (Hp drops), going down
	local hp = m:GetAttribute("Hp")
	if typeof(hp) == "number" and typeof(r.seq.hp) == "number" and hp < r.seq.hp then
		local maxHp = (m:GetAttribute("MaxHp") :: number?) or 100
		Sfx.play(if r.seq.hp - hp >= 0.2 * maxHp then "HeavyHit" else "Hit", root, m)
		HitFx.damage(m, root, r.seq.hp - hp, maxHp)
	end
	r.seq.hp = hp
	local downedNow = m:GetAttribute("Downed") ~= nil
	if downedNow and not r.seq.downed then Sfx.play("Down", root) end
	r.seq.downed = downedNow
	if skip then
		if r.seq.laserSnd then r.seq.laserSnd:Destroy(); r.seq.laserSnd = nil end
		for name in r.j do write(r, name, ID, 0) end
		r.w, r.air, r.fly, r.crawl, r.slide, r.hold, r.holdClip, r.ikW, r.ikDrop, r.ikR, r.ikL, r.wallW = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
		r.act = nil
		return
	end

	-- motion in the body's own frame (x right, z back)
	local v = root.AssemblyLinearVelocity
	local rel = root.CFrame:VectorToObjectSpace(v)
	local flat = Vector3.new(rel.X, 0, rel.Z)
	local speed = flat.Magnitude
	params.FilterDescendantsInstances = r.exclude
	local floorHit = workspace:Raycast(root.Position, Vector3.new(0, -(root.Size.Y / 2 + r.legLen + 1.2 * s), 0), params)
	local grounded = floorHit ~= nil and v.Y < 9 * s
	local flying = m:GetAttribute("Mode") == "Flight" or m:GetAttribute("Flying") == true or (CollectionService:HasTag(m, "BotUnit") and not grounded)
	if flying and not r.seq.flying then Sfx.play("Takeoff", root) end
	-- landings: dust puff on hard ones, the Land clip on any real fall (fallV = fastest fall since leaving the ground)
	if not grounded then r.seq.fallV = min(r.seq.fallV or 0, v.Y)
	elseif r.seq.fallV then
		if r.seq.fallV < -38 * s then HitFx.land(root, s, -r.seq.fallV) end
		if r.seq.fallV < -22 * s and not flying then r.landAt = clock end
		r.seq.fallV = nil
	end
	r.seq.flying = flying
	local downed = m:GetAttribute("Downed") ~= nil
	local sliding = ((m:GetAttribute("SlideUntil") :: number?) or 0) > now
	local k10, k6 = 1 - exp(-dt * 10), 1 - exp(-dt * 6)
	local inAir = not grounded and not flying and not downed
	r.air += ((if inAir then 1 else 0) - r.air) * (1 - exp(-dt * 14))
	r.airT = if inAir then r.airT + dt else 0
	r.fly += ((if flying then 1 else 0) - r.fly) * k6
	r.crawl += ((if downed then 1 else 0) - r.crawl) * k6
	r.slide += ((if sliding then 1 else 0) - r.slide) * (1 - exp(-dt * 16))
	r.w += ((if grounded and speed > 0.6 * s and not downed then 1 else 0) - r.w) * k10
	if speed > 0.3 * s then r.dir = flat.Unit end
	local dir = r.dir

	local P = r.pose
	for _, j in JN do P[j] = ID end
	-- idle, then walk / run on top (rate from the speed: the feet cover the ground they should)
	blend(P, clipOf(style, "Idle"), clock + r.idleOff, 1, s)
	local runW = clamp((speed / s - 7) / 6, 0, 1)
	local stride = locomotion(P, r, runW, s, r.w)
	if r.w > 0.01 then r.phase = (r.phase + dt * speed / (stride * s)) % 1 end

	-- air: the Jump clip while rising, then the Fall loop
	if r.air > 0.01 then
		local fallW = clamp((r.airT - 0.22) / 0.18, 0, 1)
		blend(P, Clips.get("Jump"), r.airT, r.air * (1 - fallW), s)
		blend(P, Clips.get("Fall"), clock, r.air * fallW, s)
	end
	-- flight: hover when slow, the travel pose when fast; the pitch toward the travel comes from the speed
	local flyPitch = clamp(speed / (34 * s), 0, 1)
	r.lean = r.lean:Lerp(if flying then dir * rad(72) * flyPitch else Vector3.zero, 1 - exp(-dt * 8))
	if r.fly > 0.01 then
		local superman = hero ~= "Iron" and m:GetAttribute("Mode") == "Flight"
		blend(P, Clips.get("Hover"), clock, r.fly * (1 - flyPitch), s)
		blend(P, Clips.get(if superman then "FlyDoom" else "FlyIron"), clock, r.fly * flyPitch, s)
	end
	if r.lean.Magnitude > 1e-3 then P.RootJoint = axisAngle(Y:Cross(r.lean), r.lean.Magnitude) * P.RootJoint end
	-- slide, Downed crawl (its phase only moves while crawling forward), landing
	blend(P, Clips.get("Slide"), clock, r.slide, s)
	if r.crawl > 0.01 then
		local c = Clips.get("Crawl")
		if c then
			r.crawlPh = (r.crawlPh + dt * speed / ((c.stride or 3) * s)) % 1
			blend(P, c, r.crawlPh * c.len, r.crawl, s)
		end
	end
	local land = Clips.get("Land")
	if land and clock - r.landAt < land.len then
		blend(P, land, clock - r.landAt, env(clock - r.landAt, land.len) * (1 - 0.7 * r.w) * (1 - r.air) * (1 - r.fly), s)
	end

	-- aim in torso space (the torso is posed by the root)
	local aimWorld: Vector3
	local laserOn = ((m:GetAttribute("LaserUntil") :: number?) or 0) > now
	local ld = m:GetAttribute("LaserDir")
	if laserOn and not r.seq.laserSnd then r.seq.laserSnd = Sfx.loop("LaserLoop", root)
	elseif not laserOn and r.seq.laserSnd then r.seq.laserSnd:Destroy(); r.seq.laserSnd = nil end
	if laserOn and typeof(ld) == "Vector3" and ld.Magnitude > 0.1 then
		aimWorld = ld
	elseif isLocal and workspace.CurrentCamera then
		aimWorld = workspace.CurrentCamera.CFrame.LookVector
	else
		aimWorld = root.CFrame.LookVector
	end
	local a = P.RootJoint.Rotation:Inverse() * root.CFrame:VectorToObjectSpace(aimWorld)

	-- held states (priority order): Blender clips (laser brace, block, kneel, stagger) or code holds (web arm, rifle aim)
	local holdName: string? = nil
	local holdR: CFrame?, holdL: CFrame? = nil, nil
	local anchor = m:GetAttribute("SwingAnchor")
	local channel = ((m:GetAttribute("ReviveProgress") :: number?) or 0) > 0 or ((m:GetAttribute("HealProgress") :: number?) or 0) > 0
	if downed then
		holdName = nil
	elseif laserOn then
		holdName = "Laser"
		if hero == "Iron" then holdR = point(a) end
	elseif m:GetAttribute("Blocking") then
		holdName = "Block"
	elseif typeof(anchor) == "Vector3" then
		local toAnchor = P.RootJoint.Rotation:Inverse() * root.CFrame:VectorToObjectSpace(anchor - root.Position)
		holdR, holdL = point(toAnchor), point(Vector3.new(-0.3, -0.7, -0.5))
	elseif channel then
		holdName = "Channel"
	elseif ((m:GetAttribute("StaggerUntil") :: number?) or 0) > now then
		holdName = "Stagger"
	elseif r.gun and not m:GetAttribute("Sprinting") then -- rifle at the shoulder, aimed; left hand on the handguard
		local kick = rad(9) * exp(-(clock - r.shotAt) / 0.05)
		holdR = axisAngle(X, kick) * point(a + Vector3.new(-0.22, 0, 0))
		holdL = axisAngle(X, kick) * point(a + Vector3.new(0.62, -0.05, 0))
		if m:GetAttribute("Reloading") then holdL = point(Vector3.new(0.75, -0.6, -0.4)) * axisAngle(X, rad(10) * math.sin(clock * 14)) end
	end
	if holdName then r.holdName = holdName end
	r.holdClip += ((if holdName then 1 else 0) - r.holdClip) * (1 - exp(-dt * 12))
	if r.holdName and r.holdClip > 0.002 then
		local c = clipOf(style, r.holdName)
		blend(P, c, clock, r.holdClip, s, false, UPPER)
		blend(P, c, clock, r.holdClip * (1 - 0.8 * r.w), s, false, LOWER) -- legs keep walking while moving
	elseif r.holdClip <= 0.002 then
		r.holdName = nil
	end
	r.hold += ((if holdR or holdL then 1 else 0) - r.hold) * (1 - exp(-dt * 14))
	if holdR then P["Right Shoulder"] = P["Right Shoulder"]:Lerp(holdR, r.hold) end
	if holdL then P["Left Shoulder"] = P["Left Shoulder"]:Lerp(holdL, r.hold) end

	-- one-shot on top (upper body fully, lower body only while standing), strikes pitched toward the aim
	local act = r.act
	if act and not downed then
		local t = clock - r.actAt
		if t >= act.len then
			r.act = nil
		else
			local e = env(t, act.len)
			local mirror = r.actKind == "Punch" and r.actSide < 0
			blend(P, act, t, e, s, mirror, UPPER)
			blend(P, act, t, e * (1 - 0.75 * r.w), s, mirror, LOWER)
			if AIMED[r.actKind] and a.Magnitude > 1e-3 then
				local tilt = axisAngle(X, asin(clamp(a.Unit.Y, -0.8, 0.8)) * e)
				P["Right Shoulder"] = tilt * P["Right Shoulder"]
				P["Left Shoulder"] = tilt * P["Left Shoulder"]
			end
		end
	end
	if laserOn then P.Neck = look(a, rad(70)) end -- the beam comes from the head: face it

	-- Spider on a wall: the owner marks it (Crawling, local only); other clients see a Spider whose body is not upright
	local wallOn = hero == "Spider" and not downed and (m:GetAttribute("Crawling") ~= nil
		or (not isLocal and root.CFrame.UpVector.Y < 0.55 and anchor == nil))
	r.wallW += ((if wallOn then 1 else 0) - r.wallW) * (1 - exp(-dt * 12))
	if r.wallW > 0.002 then
		wallPose(r, P, s, if wallOn then root.AssemblyLinearVelocity.Magnitude else 0, clock, dt)
	elseif next(r.wall.plant) then
		table.clear(r.wall.plant); table.clear(r.wall.stepT)
	end

	-- feet meet uneven ground (standing / walking; less while running, none in the air, crawling or sliding)
	local ikTarget = if grounded and floorHit and r.fly < 0.3 and r.crawl < 0.3 and r.slide < 0.3 and r.wallW < 0.3 and r.holdName ~= "Channel"
		then 1 - 0.7 * r.w * runW else 0
	r.ikW += (ikTarget - r.ikW) * k10
	if r.ikW > 0.01 and floorHit then footIK(r, P, s, floorHit.Position.Y, 1 - exp(-dt * 14)) end

	-- everything is clip-driven now, so every joint is ours at full weight
	for _, j in JN do write(r, j, P[j], 1) end
end

function CharacterAnim.Start()
	local seen: { [Model]: boolean } = {}
	RunService.PreSimulation:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		local now, clock = workspace:GetServerTimeNow(), os.clock()
		local localChar = player.Character
		table.clear(seen)
		local function consider(m: Model?)
			if not m or seen[m] or not m.Parent then return end
			seen[m] = true
			local r = rigOf(m)
			if not r then return end
			if (r.root.Position - camPos).Magnitude > RANGE then return end
			update(r, min(dt, 0.1), now, clock, m == localChar)
		end
		for _, p in Players:GetPlayers() do consider(p.Character) end
		for _, tag in TAGS do
			for _, m in CollectionService:GetTagged(tag) do if m:IsA("Model") then consider(m) end end
		end
		for m in rigs do if not m.Parent then rigs[m] = nil end end
	end)
end

return CharacterAnim
