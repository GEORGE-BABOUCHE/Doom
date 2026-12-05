--!strict
-- Hero input -> intents (keys 1-4 + V; Block is a hold) and the client-side parts of hero movement: the server validates and
-- sets an attribute, THIS client applies velocity to its own character (the server cannot reliably push a client-owned assembly).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Aim = require(script.Parent.Aim)
local Inputs = require(script.Parent.Inputs)
local Flight = require(script.Parent.Flight)
local Status = require(script.Parent.Status)
local Cling = require(script.Parent.Cling)
local Mover = require(script.Parent.Mover)

local player = Players.LocalPlayer
local HeroController = {}

function HeroController.Start()
	local actions = Inputs.Start()
	local function send(slot: string, hold: boolean)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local d = ch and root and Aim.dir(ch, root, 1.5)
		NetWorkEvents.Hero.Use:FireServer(slot, d or Vector3.zAxis, hold)
	end
	local held: { InputAction } = {}
	for slot, name in { M = "Attack", ["1"] = "Ab1", ["2"] = "Ab2", ["3"] = "Ab3", ["4"] = "Ab4", U = "Ult" } do
		local a = actions["Hero" .. name]
		a.Pressed:Connect(function() send(slot, true) end)
		a.Released:Connect(function() send(slot, false) end) -- M1 repeat, Block and Gamma Leap use the release; the server ignores it elsewhere
		if slot == "M" or slot == "1" or slot == "2" then table.insert(held, a) end
	end

	-- Iron Man flight: double-tap of the platform's jump asks the server to toggle it ("F"); the server meters fuel and sets Flying.
	local lastJump = -1
	local clinger = Cling.new()
	local jumpLock, holdGuard = 0, false
	UserInputService.InputEnded:Connect(function(input) if input.KeyCode == Enum.KeyCode.Space then holdGuard = false end end)
	UserInputService.JumpRequest:Connect(function()
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if ch and root and hum and ch:GetAttribute("Hero") == "Spider" then -- Spider-Man: jump near a wall to crawl on it, jump again to leap off
			-- one toggle per press: a held key repeats JumpRequest, so ignore it until released (and for 0.3 s, for touch)
			if os.clock() < jumpLock or (holdGuard and UserInputService:IsKeyDown(Enum.KeyCode.Space)) then return end
			jumpLock, holdGuard = os.clock() + 0.3, UserInputService:IsKeyDown(Enum.KeyCode.Space)
			clinger:jump(ch, root, hum)
			return
		end
		if not ch or ch:GetAttribute("Hero") ~= "Iron" then return end
		local t = os.clock()
		if t - lastJump < Config.Heroes.Iron.Flight.DoubleTapSeconds and t - lastJump > 0.05 then
			lastJump = -1
			send("F", true)
		else
			lastJump = t
		end
	end)
	local flyer = Flight.new()

	-- Scripted movement (Client/Mover): the server bumps MoveSeq (+ MoveKind/Secs/Vel/Speed/Carry); this client takes its own character over
	-- for the move so the Humanoid / mass / friction cannot fight it. Web Swing is a grapple Mover while SwingAnchor is set.
	local lastCh: Model?, lastMove = nil, 0
	local aimAcc = 0
	local grappleAt: Vector3? = nil
	RunService.Heartbeat:Connect(function(dt: number)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (ch and root) then return end
		local seq = ch:GetAttribute("MoveSeq")
		if lastCh ~= ch then -- a new character: skip stale values
			lastCh, lastMove, grappleAt = ch, (if typeof(seq) == "number" then seq else 0), nil
			clinger.on = false
			Mover.stop()
		end
		local hum0 = ch:FindFirstChildOfClass("Humanoid")
		if typeof(seq) == "number" and seq ~= lastMove then
			lastMove = seq
			local kind = ch:GetAttribute("MoveKind")
			local secs = (ch:GetAttribute("MoveSecs") :: number?) or 0.2
			local carry = (ch:GetAttribute("MoveCarry") :: number?) or 0.3
			local vel = (ch:GetAttribute("MoveVel") :: Vector3?) or Vector3.zero
			local speed = (ch:GetAttribute("MoveSpeed") :: number?) or 0
			if kind == "stop" then Mover.stop()
			elseif kind == "dash" then -- along the move input if there is one, otherwise where the camera looks
				local cam = workspace.CurrentCamera
				local md = if hum0 then hum0.MoveDirection else Vector3.zero
				local dir = if md.Magnitude > 0.1 then md.Unit elseif cam then cam.CFrame.LookVector else root.CFrame.LookVector
				if dir.Y < 0 and hum0 and hum0.FloorMaterial ~= Enum.Material.Air then dir = Vector3.new(dir.X, 0, dir.Z).Unit end -- on the ground a downward look must not dig into the floor
				Mover.start(ch, { kind = "dash", secs = secs, speed = speed, dir = dir, carry = carry, vel = Vector3.zero })
			elseif kind == "ballistic" then Mover.start(ch, { kind = "ballistic", secs = secs, vel = vel, hold = (ch:GetAttribute("MoveHold") :: number?) or 0.12, carry = carry })
			elseif kind == "fly" then Mover.start(ch, { kind = "fly", secs = secs, speed = speed, carry = carry, vel = Vector3.zero })
			else Mover.start(ch, { kind = "vel", secs = secs, vel = vel, carry = carry }) end
		end
		-- Web Swing = grappling hook: SwingAnchor set -> reel to it at a fixed speed (point A to B); cleared (key released, arrived, timed out) -> let go.
		local anchor = ch:GetAttribute("SwingAnchor")
		if typeof(anchor) == "Vector3" then
			if grappleAt ~= anchor then
				grappleAt = anchor
				Mover.start(ch, { kind = "grapple", secs = 4, target = anchor, speed = Config.Heroes.Spider.Swing.Speed, carry = 0.6, vel = Vector3.zero })
			end
		elseif grappleAt then
			grappleAt = nil
			Mover.stop()
		end
		-- Spider-Man wall crawl (Client/Cling): toggled by jump, yields to a scripted move such as the web swing
		if hum0 and clinger.on then
			if ch:GetAttribute("Hero") ~= "Spider" then clinger:stop(ch, root, hum0)
			elseif Mover.isActive() then clinger:stop(ch, root, hum0, nil, true)
			else clinger:step(ch, root, hum0, dt) end
		end
		-- Iron Man flight: paused while a scripted move owns the character
		if hum0 then
			if ch:GetAttribute("Flying") and ch:GetAttribute("Hero") == "Iron" then
				local F = Config.Heroes.Iron.Flight
				if Mover.isActive() then
					if flyer.lv then flyer.lv.Enabled = false end
					flyer.vel = root.AssemblyLinearVelocity
				else
					if flyer.lv then flyer.lv.Enabled = true end
					flyer:step(root, hum0, dt, { speed = F.Speed, vertical = F.Vertical, ceiling = F.Ceiling, accel = F.Accel, slow = Status.speedMult(ch),
						up = UserInputService:IsKeyDown(Enum.KeyCode.Space), down = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl), face = true })
				end
			else
				flyer:stop(hum0)
			end
		end
		aimAcc += dt -- fresh aim while M1 / a hold ability is down, or while Iron Man's laser channels (the server aims the beam with it)
		if aimAcc >= 0.05 then
			aimAcc = 0
			local channel = (ch:GetAttribute("LaserUntil") :: number? or 0) > workspace:GetServerTimeNow() or (ch:GetAttribute("BeamUntil") :: number? or 0) > workspace:GetServerTimeNow()
			local any = channel
			if not any then for _, a in held do if a:GetState() then any = true; break end end end
			if any then NetWorkEvents.Hero.Aim:FireServer(Aim.dir(ch, root, 1.5)) end
		end
	end)

	-- Hulk charge previews (local parts): Gamma Leap shows the arc and the landing zone (its radius grows with the charge); Boulder Throw
	-- shows the line it will fly and the rock size. Driven by the LeapStart / BoulderStart attributes (the same ones the HUD meter reads).
	local previews: { Part } = {}
	local function part(i: number, shape: Enum.PartType): Part
		local p = previews[i]
		if not p then
			p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material = true, false, false, false, false, Enum.Material.Neon
			p.Color, p.Transparency, p.Parent = Color3.fromRGB(110, 220, 90), 0.45, workspace
			previews[i] = p
		end
		p.Shape = shape
		return p
	end
	local function hidePreviews() for i, p in previews do p:Destroy(); previews[i] = nil end end
	local function lerp(r: { number }, p: number): number return r[1] + (r[2] - r[1]) * p end
	RunService.RenderStepped:Connect(function()
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local H = Config.Heroes.Hulk
		local leapAt, boulderAt = ch and ch:GetAttribute("LeapStart"), ch and ch:GetAttribute("BoulderStart")
		if not (ch and root) or (typeof(leapAt) ~= "number" and typeof(boulderAt) ~= "number") then
			if next(previews) then hidePreviews() end
			return
		end
		local aim = Aim.dir(ch, root, 1.5)
		local flat = Vector3.new(aim.X, 0, aim.Z)
		flat = if flat.Magnitude < 1e-3 then root.CFrame.LookVector else flat.Unit
		if typeof(leapAt) == "number" then
			local p = math.clamp((workspace:GetServerTimeNow() - leapAt) / H.Leap.MaxCharge, 0, 1)
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { ch }
			local pos, vel, t = root.Position, flat * lerp(H.Leap.Forward, p) + Vector3.new(0, lerp(H.Leap.Up, p), 0), 0
			local landing, n = pos, 0
			while t < 5 do -- same motion as the server's burst: held velocity for Seconds, then free fall
				if t >= H.Leap.Seconds then vel += Vector3.new(0, -workspace.Gravity * 0.05, 0) end
				local nextPos = pos + vel * 0.05
				local hit = workspace:Raycast(pos, nextPos - pos, params)
				if hit then landing = hit.Position; break end
				pos, landing, t = nextPos, nextPos, t + 0.05
				if math.floor(t / 0.15) ~= math.floor((t - 0.05) / 0.15) and n < 20 then
					n += 1
					local d = part(n, Enum.PartType.Ball)
					d.Size, d.Position = Vector3.one * 0.8, pos
				end
			end
			for i = n + 1, #previews do if previews[i] and previews[i].Shape == Enum.PartType.Ball then previews[i]:Destroy(); previews[i] = nil end end
			local r = lerp(H.Leap.Radius, p) * H.Leap.PreviewScale -- the real blast is much bigger than the marker
			local ring = part(30, Enum.PartType.Cylinder)
			ring.Size, ring.CFrame = Vector3.new(0.3, r * 2, r * 2), CFrame.new(landing + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		else
			local p = math.clamp((workspace:GetServerTimeNow() - (boulderAt :: number)) / H.Boulder.MaxCharge, 0, 1)
			local origin = root.Position + flat * 3 + Vector3.new(0, 3.5, 0)
			local len = H.Boulder.Range
			local line = part(1, Enum.PartType.Block)
			line.Size, line.CFrame, line.Transparency = Vector3.new(0.25, 0.25, len), CFrame.lookAt(origin, origin + aim) * CFrame.new(0, 0, -len / 2), 0.6
			local rock = part(2, Enum.PartType.Ball)
			rock.Size, rock.Position = Vector3.one * lerp(H.Boulder.Radius, p) * 2, origin + aim * len
			for i = 3, #previews do if previews[i] then previews[i]:Destroy(); previews[i] = nil end end
		end
	end)

	-- Captain America's block indicator: a shield screen in front of anyone with Blocking set (drawn locally for everybody to see).
	local screens: { [Model]: Part } = {}
	RunService.RenderStepped:Connect(function()
		for ch, scr in screens do
			if not ch.Parent or not ch:GetAttribute("Blocking") then scr:Destroy(); screens[ch] = nil end
		end
		for _, ch in CollectionService:GetTagged("SurvivorUnit") do
			local root = ch:IsA("Model") and ch:GetAttribute("Blocking") and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local scr = screens[ch :: Model]
				if not scr then
					scr = Instance.new("Part")
					scr.Shape, scr.Anchored, scr.CanCollide, scr.CanQuery, scr.CanTouch, scr.CastShadow = Enum.PartType.Cylinder, true, false, false, false, false
					scr.Material, scr.Color, scr.Size, scr.Parent = Enum.Material.Neon, Color3.fromRGB(90, 160, 255), Vector3.new(0.35, 7, 7), workspace
					screens[ch :: Model] = scr
				end
				local left = ((ch:GetAttribute("BlockUntil") :: number?) or 0) - workspace:GetServerTimeNow()
				scr.Transparency = if left < 0.5 then 0.75 + 0.2 * math.sin(os.clock() * 30) else 0.6 -- flickers when it is about to drop
				scr.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 0.5, 0) + root.CFrame.LookVector * 3.2, root.Position + root.CFrame.LookVector * 10 + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, math.rad(90), 0)
			end
		end
	end)

	-- Web ropes for every character that is swinging (attributes replicate), drawn locally.
	local ropes: { [Model]: Part } = {}
	RunService.RenderStepped:Connect(function()
		for ch, rope in ropes do
			local a = ch:GetAttribute("SwingAnchor")
			if not ch.Parent or typeof(a) ~= "Vector3" then rope:Destroy(); ropes[ch] = nil end
		end
		for _, ch in CollectionService:GetTagged("SurvivorUnit") do
			local a = ch:GetAttribute("SwingAnchor")
			local root = ch:IsA("Model") and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if typeof(a) == "Vector3" and root then
				local rope = ropes[ch :: Model]
				if not rope then
					rope = Instance.new("Part")
					rope.Anchored, rope.CanCollide, rope.CanQuery, rope.CanTouch, rope.CastShadow = true, false, false, false, false
					rope.Material, rope.Color, rope.Parent = Enum.Material.Neon, Color3.new(1, 1, 1), workspace
					ropes[ch :: Model] = rope
				end
				local from = root.Position + Vector3.new(0, 1, 0)
				local len = (a - from).Magnitude
				rope.Size = Vector3.new(0.12, 0.12, len)
				rope.CFrame = CFrame.lookAt(from, a) * CFrame.new(0, 0, -len / 2)
			end
		end
	end)
end

return HeroController
