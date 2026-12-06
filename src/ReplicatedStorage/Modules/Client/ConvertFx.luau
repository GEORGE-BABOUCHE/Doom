--!strict
-- Doombot conversion, visual only (every client): while a player's `ConvertAt` is set (ConversionService countdown / rebuild) a
-- surgeon drone flies down to their ragdolled body, cuts it limb by limb with a laser (sparks; each limb turns into red metal),
-- then flashes and flies off when the server spawns the Doombot (ConvertAt cleared, body destroyed by LoadCharacter).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)

local ConvertFx = {}
local LIMBS = { "Left Leg", "Right Leg", "Left Arm", "Right Arm", "Torso", "Head" } -- R6 surgery order
local RED, DARK = Color3.fromRGB(90, 255, 130), Color3.fromRGB(45, 45, 50) -- RED = Doom's green (the eye / light / welds glow in it)

local function part(parent: Instance, shape: Enum.PartType, size: Vector3, color: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = shape, size, color, mat
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- Placeholder drone: dark core, red eye, spinning rotor ring, red light. Returns the model, its parts and the eye attachment.
local function drone(): (Model, { BasePart }, Attachment)
	local m = Instance.new("Model")
	m.Name = "SurgeonDrone"
	local core = part(m, Enum.PartType.Ball, Vector3.one * 1.8, DARK, Enum.Material.Metal)
	local eye = part(m, Enum.PartType.Ball, Vector3.one * 0.7, RED, Enum.Material.Neon)
	local ring = part(m, Enum.PartType.Cylinder, Vector3.new(0.2, 3.4, 3.4), DARK, Enum.Material.DiamondPlate)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = RED, 10, 2
	light.Parent = eye
	local att = Instance.new("Attachment")
	att.Parent = eye
	m.Parent = workspace
	return m, { core, eye, ring }, att
end

local function play(p: Player, body: Model)
	local torso = body:FindFirstChild("Torso") :: BasePart?
	if not torso then return end
	local m, parts, eyeAtt = drone()
	local core, eye, ring = parts[1], parts[2], parts[3]
	-- laser + sparks on a target attachment that hops from limb to limb
	local target = Instance.new("Attachment")
	target.Parent = torso
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1, beam.Width0, beam.Width1, beam.FaceCamera, beam.LightEmission = eyeAtt, target, 0.15, 0.08, true, 1
	beam.Color, beam.Enabled = ColorSequence.new(Color3.fromRGB(255, 80, 60)), false
	beam.Parent = eye
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture, sparks.Rate, sparks.Speed, sparks.SpreadAngle = "rbxasset://textures/particles/sparkles_main.dds", 0, NumberRange.new(6, 12), Vector2.new(70, 70)
	sparks.Lifetime, sparks.Size, sparks.LightEmission, sparks.Acceleration = NumberRange.new(0.2, 0.45), NumberSequence.new(0.25, 0), 1, Vector3.new(0, -25, 0)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 70, 40))
	sparks.Parent = target

	local start = os.clock()
	local total = math.max(1, ((p:GetAttribute("ConvertAt") :: number?) or 0) - workspace:GetServerTimeNow())
	local from = torso.Position + Vector3.new(math.random(-20, 20), 45, math.random(-20, 20))
	local FLY_IN = math.min(1.2, total * 0.25)
	local step = (total - FLY_IN) / (#LIMBS + 0.5) -- time per limb, a little left for the final flash
	local done, cut, nextCut = false, 0, FLY_IN
	local pos = from
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt: number)
		local t = os.clock() - start
		local finished = done or not body.Parent or p:GetAttribute("ConvertAt") == nil
		if not finished then
			local hover = torso.Position + Vector3.new(0, 4 + math.sin(t * 3) * 0.3, 0)
			local a = math.clamp(t / FLY_IN, 0, 1)
			pos = from:Lerp(hover, 1 - (1 - a) ^ 3) -- ease out into the hover spot
			if t >= nextCut and cut < #LIMBS then -- next limb: aim the laser there and turn the previous one into metal
				cut += 1
				nextCut += step
				local limb = body:FindFirstChild(LIMBS[cut]) :: BasePart?
				if limb then
					target.Parent = limb
					beam.Enabled = true
					sparks:Emit(25)
					task.delay(step * 0.8, function()
						if limb.Parent then limb.Color, limb.Material = Color3.fromRGB(132, 138, 154), Enum.Material.SmoothPlastic end -- Doombot plating
						for _, d in limb:GetChildren() do if d:IsA("Decal") then d.Transparency = 1 end end -- the face goes too
					end)
				end
			end
			if beam.Enabled and math.random() < 0.3 then sparks:Emit(3) end
		else
			if not done then -- conversion: flash where the body was, the drone leaves
				done = true
				beam.Enabled = false
				local flash = part(workspace, Enum.PartType.Ball, Vector3.one * 2, Color3.fromRGB(255, 90, 70), Enum.Material.Neon)
				flash.Position, flash.Transparency = torso.Position, 0.2
				local tw = TweenService:Create(flash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 9, Transparency = 1 })
				tw.Completed:Once(function() flash:Destroy() end)
				tw:Play()
				start = os.clock()
			end
			local leave = os.clock() - start
			pos += Vector3.new(0, 30, 0) * dt
			if leave > 1.5 then
				conn:Disconnect()
				m:Destroy()
				target:Destroy()
				return
			end
		end
		local cf = CFrame.new(pos) * CFrame.Angles(0, t * 1.5, 0)
		core.CFrame = cf
		eye.CFrame = cf * CFrame.new(0, -0.75, 0)
		ring.CFrame = cf * CFrame.Angles(0, t * 12, math.pi / 2)
	end)
end

function ConvertFx.Start()
	local function watch(p: Player)
		p:GetAttributeChangedSignal("ConvertAt"):Connect(function()
			if p:GetAttribute("ConvertAt") == nil then return end
			local body = p.Character
			if body and ((body:GetAttribute("Hp") :: number?) or 1) <= 0 then play(p, body) end -- mid-round joiners (no body) skip it
		end)
	end
	for _, p in Players:GetPlayers() do watch(p) end
	Players.PlayerAdded:Connect(watch)
end

return ConvertFx
