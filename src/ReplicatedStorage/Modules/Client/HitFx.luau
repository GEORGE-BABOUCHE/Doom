--!strict
-- Hit feedback (client only, visual): floating damage numbers (summed per target over a short window so rifle fire stays
-- readable), a white flash on the body that was hit, and a cartoon dust puff on hard landings. CharacterAnim calls
-- `damage` when a combatant's replicated Hp drops and `land` when a falling body touches down.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Vfx = require(script.Parent.Vfx)

local HitFx = {}
local WINDOW = 0.15 -- seconds of damage summed into one number
local pending: { [Model]: { amount: number, at: number, root: BasePart, big: boolean } } = {}
local flashes: { [Model]: Highlight } = {}
local lastFlash: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local FLASH = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RISE = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function number(root: BasePart, amount: number, big: boolean)
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.AlwaysOnTop, gui.MaxDistance = UDim2.fromOffset(110, 44), true, 160
	gui.StudsOffsetWorldSpace = Vector3.new((math.random() - 0.5) * 2, root.Size.Y * 1.6 + 1, 0)
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	t.Text, t.Font, t.TextScaled = tostring(math.floor(amount + 0.5)), Enum.Font.GothamBlack, true
	t.TextColor3 = if big then Color3.fromRGB(255, 210, 60) else Color3.new(1, 1, 1)
	t.TextStrokeTransparency, t.TextStrokeColor3 = 0, Color3.fromRGB(20, 18, 28)
	t.Parent = gui
	gui.Adornee, gui.Parent = root, root
	TweenService:Create(gui, RISE, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(t, RISE, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 0.75)
end

-- Red screen edges when the local player is hit (4 edge frames, gradient fading inward), stronger for bigger hits.
local hurt: { Frame } = {}
local function vignette(strength: number)
	if #hurt == 0 then
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "HurtVignette", true, false, -1
		for _, spec in { { UDim2.fromScale(1, 0.22), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.22), UDim2.fromScale(0, 0.78), -90 },
			{ UDim2.fromScale(0.16, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.16, 1), UDim2.fromScale(0.84, 0), 180 } } do
			local f = Instance.new("Frame")
			f.Size, f.Position, f.BorderSizePixel = spec[1] :: UDim2, spec[2] :: UDim2, 0
			f.BackgroundColor3, f.BackgroundTransparency = Color3.fromRGB(220, 30, 30), 1
			local g = Instance.new("UIGradient")
			g.Rotation, g.Transparency, g.Parent = spec[3] :: number, NumberSequence.new(0, 1), f
			f.Parent = gui
			table.insert(hurt, f)
		end
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	for _, f in hurt do
		f.BackgroundTransparency = 1 - 0.55 * strength
		TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	end
end

-- A combatant lost `amount` Hp (replicated). The local player's own body gets the flash + red screen edges (no number).
function HitFx.damage(model: Model, root: BasePart, amount: number, maxHp: number)
	-- a pop of stars on the body (bigger for big hits)
	local big = amount >= 0.05 * maxHp
	Vfx.burst(root.Position, { tex = Vfx.TEX.star, color = Color3.fromRGB(255, 245, 210), n = if big then 5 else 2, speed = NumberRange.new(8, 16), size = if big then 1.1 else 0.7, life = 0.3, emission = 1 })
	local h = flashes[model]
	if not h or not h.Parent then
		h = Instance.new("Highlight")
		h.FillColor, h.OutlineTransparency, h.FillTransparency, h.DepthMode = Color3.new(1, 1, 1), 1, 1, Enum.HighlightDepthMode.Occluded
		h.Parent = model
		flashes[model] = h
		model.Destroying:Once(function() flashes[model] = nil end)
	end
	-- big hits always flash; chip damage (rifle fire on Doom) at most every 0.25 s and fainter, or the body stays white
	local now, heavy = os.clock(), amount >= 0.05 * maxHp
	if heavy or now - (lastFlash[model] or 0) > 0.25 then
		lastFlash[model] = now
		h.FillTransparency = if heavy then 0.3 else 0.65
		TweenService:Create(h, FLASH, { FillTransparency = 1 }):Play()
	end
	if model == Players.LocalPlayer.Character then vignette(math.clamp(amount / maxHp * 4, 0.35, 1)); return end
	local p = pending[model]
	if not p then
		p = { amount = 0, at = os.clock(), root = root, big = false }
		pending[model] = p
		task.delay(WINDOW, function()
			pending[model] = nil
			if p.root.Parent then number(p.root, p.amount, p.big) end
		end)
	end
	p.amount += amount
	p.big = p.big or amount >= 0.2 * maxHp
end

-- Hard landing: a ring of small dust cubes that spread and fade (scaled with the body).
function HitFx.land(root: BasePart, scale: number, fallSpeed: number)
	local n = 7
	local base = root.Position - Vector3.new(0, root.Size.Y * 1.5, 0) -- R6: feet are 1.5 root heights below its centre
	local strength = math.clamp(fallSpeed / 80, 0.4, 1.4) * scale
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = Instance.new("Part")
		p.Size = Vector3.one * (0.5 + math.random() * 0.5) * strength
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(210, 196, 172)
		p.CFrame = CFrame.new(base + dir * 0.8 * scale) * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
		p.Parent = workspace
		TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(base + dir * 3.5 * strength + Vector3.new(0, 0.6 * strength, 0)) * CFrame.Angles(math.random() * 3, math.random() * 3, 0),
			Size = Vector3.one * 0.1, Transparency = 1,
		}):Play()
		Debris:AddItem(p, 0.5)
	end
	Vfx.dust(base, strength * 0.8, 8)
end

return HitFx
