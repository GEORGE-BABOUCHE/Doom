--!strict
-- Placeholder HUD from plain Frames, all read from replicated attributes (character: Hp/MaxHp/Shield/Bleed/Ammo/Charges,
-- Doom character: Cd*, player: Role, workspace: Phase).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Sfx = require(script.Parent.Sfx)
local Config = require(ReplicatedStorage.Modules.Shared.Config)

local Hud = {}
local player = Players.LocalPlayer

local function frame(parent: Instance, size: UDim2, pos: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel = size, pos, color, 0
	f.Parent = parent
	return f
end

local function text(parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2?): TextLabel
	local t = Instance.new("TextLabel")
	t.Size, t.Position, t.AnchorPoint = size, pos, anchor or Vector2.zero
	t.BackgroundTransparency, t.TextColor3, t.TextScaled, t.Font = 1, Color3.new(1, 1, 1), true, Enum.Font.GothamBold
	t.TextStrokeTransparency = 0.4
	t.Parent = parent
	return t
end

local function round(g: GuiObject, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, px), g
end

local function bar(parent: Instance, size: UDim2, pos: UDim2, fillColor: Color3): (Frame, TextLabel)
	local bg = frame(parent, size, pos, Color3.fromRGB(20, 18, 28))
	bg.BackgroundTransparency = 0.25
	local fill = frame(bg, UDim2.fromScale(1, 1), UDim2.new(), fillColor)
	round(bg, 6); round(fill, 6)
	return fill, text(bg, UDim2.fromScale(1, 1), UDim2.new())
end

-- A light "damage trail" behind a bar's fill that eases down to it, so each chunk of damage reads. Returns the setter.
local function trailOf(fill: Frame): (number) -> ()
	local bg = fill.Parent :: Frame
	local t = frame(bg, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(255, 236, 200))
	round(t, 6)
	t.ZIndex, fill.ZIndex = 1, 2
	for _, c in bg:GetChildren() do if c:IsA("TextLabel") then c.ZIndex = 3 end end
	local shown, lastT = 1, os.clock()
	return function(f: number)
		local now = os.clock()
		local dt = now - lastT
		lastT = now
		shown = if f >= shown then f else shown + (f - shown) * (1 - math.exp(-dt * 2.5))
		t.Size, fill.Size = UDim2.fromScale(shown, 1), UDim2.fromScale(f, 1)
	end
end

local function attr(m: Instance?, name: string, default: number): number
	local v = m and m:GetAttribute(name)
	return if typeof(v) == "number" then v else default
end

local function cd(m: Instance?, name: string): string
	local left = attr(m, name, 0) - workspace:GetServerTimeNow()
	return if left > 0 then string.format("%.0fs", left) else "READY"
end

-- Passive meters a hero may carry (character attributes): Hulk Rage, Thor static charge, Iron Man fuel, Mjolnir state.
local function heroExtra(ch: Instance?): string
	if not ch then return "" end
	local s = ""
	if typeof(ch:GetAttribute("Rage")) == "number" then s ..= ` · RAGE {math.floor(attr(ch, "Rage", 0))}` end
	if typeof(ch:GetAttribute("Charge")) == "number" then s ..= ` · CHARGE {attr(ch, "Charge", 0)}/{Config.Heroes.Thor.Charge.Max}` end
	if ch:GetAttribute("Hero") == "Iron" then s ..= ` · FUEL {math.floor(attr(ch, "Fuel", 0))} (double-tap jump flies)` end
	if ch:GetAttribute("HammerAway") then s ..= " · MJOLNIR AWAY (1 recalls)" end
	return s
end

function Hud.Start()
	-- the game draws its own HP (bar + HitFx red edges): Roblox's health bar would duplicate it and flash the whole screen red
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "Hud", false, true
	local myFill, myLabel = bar(gui, UDim2.fromOffset(260, 26), UDim2.new(0, 16, 1, -46), Color3.fromRGB(60, 190, 80))
	local shieldFill, shieldLabel = bar(gui, UDim2.fromOffset(260, 14), UDim2.new(0, 16, 1, -66), Color3.fromRGB(80, 160, 255))
	local bleedLabel = text(gui, UDim2.fromOffset(260, 20), UDim2.new(0, 16, 1, -90))
	bleedLabel.TextColor3 = Color3.fromRGB(255, 90, 90)
	local fuelFill, fuelLabel = bar(gui, UDim2.fromOffset(260, 14), UDim2.new(0, 16, 1, -112), Color3.fromRGB(255, 170, 40))
	local overFill, overLabel = bar(gui, UDim2.fromOffset(260, 14), UDim2.new(0, 16, 1, -132), Color3.fromRGB(90, 230, 120)) -- Doom's gamma green
	local ammo = text(gui, UDim2.fromOffset(200, 34), UDim2.new(1, -216, 1, -90))
	ammo.TextXAlignment = Enum.TextXAlignment.Right
	local kit = text(gui, UDim2.fromOffset(520, 24), UDim2.new(1, -536, 1, -50))
	kit.TextXAlignment = Enum.TextXAlignment.Right
	local bossBar = frame(gui, UDim2.fromOffset(420, 22), UDim2.new(0.5, -210, 0, 40), Color3.new())
	bossBar.BackgroundTransparency = 1
	local bossFill, bossLabel = bar(bossBar, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(40, 150, 80))
	local setBoss, setMine = trailOf(bossFill), trailOf(myFill)
	local bossShield = frame(bossBar, UDim2.fromScale(1, 0.25), UDim2.fromScale(0, 1), Color3.fromRGB(80, 160, 255))
	local cross = frame(gui, UDim2.fromOffset(6, 6), UDim2.new(0.5, -3, 0.5, -3), Color3.new(1, 1, 1))
	local big = text(gui, UDim2.fromOffset(700, 90), UDim2.fromScale(0.5, 0.3), Vector2.new(0.5, 0.5))
	big.TextStrokeTransparency = 0
	-- round start: a 2 s "SURVIVE!" / "HUNT THEM DOWN" with a scale pop and an impact
	local combatAt = -10
	local bigScale = Instance.new("UIScale")
	bigScale.Parent = big
	workspace:GetAttributeChangedSignal("Phase"):Connect(function()
		if workspace:GetAttribute("Phase") ~= "Combat" then return end
		combatAt = os.clock()
		bigScale.Scale = 1.8
		TweenService:Create(bigScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Sfx.play("Slam")
	end)
	-- Spider-Sense: a flash on the screen edge pointing toward Doom's attack (SenseSeq/SenseDir/SenseKind on the character)
	local sense = text(gui, UDim2.fromOffset(220, 40), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	sense.TextColor3, sense.Visible = Color3.fromRGB(255, 70, 70), false
	local senseSeq, senseUntil = nil, 0
	local leapFill, leapLabel = bar(gui, UDim2.fromOffset(180, 12), UDim2.new(0.5, -90, 0.5, 44), Color3.fromRGB(110, 220, 90))
	leapLabel.Text = ""
	local leapBar = leapFill.Parent :: Frame
	leapBar.Visible = false
	-- Hero picker (Prep only, Soldiers only): one button per hero that has a built kit; the server validates caps. Click again to clear.
	local picker = frame(gui, UDim2.fromOffset(190, 34), UDim2.new(0.5, -95, 0, 120), Color3.new())
	picker.BackgroundTransparency = 1
	local pickList = Instance.new("UIListLayout")
	pickList.Padding, pickList.Parent = UDim.new(0, 4), picker
	local pickButtons: { [string]: TextButton } = {}
	for id, def in Config.Heroes :: any do
		if def.Abilities then
			local b = Instance.new("TextButton")
			b.Size, b.Text, b.TextScaled, b.TextSize, b.Font = UDim2.fromOffset(190, 34), def.Name, false, 16, Enum.Font.GothamBold
			round(b, 8)
			b.TextColor3, b.BackgroundColor3 = Color3.new(1, 1, 1), Color3.fromRGB(40, 40, 60)
			b.Parent = picker
			b.Activated:Connect(function() NetWorkEvents.Hero.Pick:FireServer(if player:GetAttribute("HeroPick") == id then "" else id) end)
			pickButtons[id] = b
		end
	end
	-- Hero shop (lobby only): heroes are bought with Cash (GDD 15 prices = Config.Heroes[id].Unlock); the server checks everything.
	local owned: { [string]: boolean } = {}
	local cashNow = 0
	local shop = frame(gui, UDim2.fromOffset(260, 0), UDim2.new(0, 16, 0.5, -150), Color3.fromRGB(20, 18, 28))
	shop.AutomaticSize, shop.BackgroundTransparency, shop.Visible = Enum.AutomaticSize.Y, 0.25, false
	round(shop, 12)
	local shopList = Instance.new("UIListLayout")
	shopList.Padding, shopList.SortOrder, shopList.Parent = UDim.new(0, 4), Enum.SortOrder.LayoutOrder, shop
	local shopPad = Instance.new("UIPadding")
	shopPad.PaddingTop, shopPad.PaddingBottom, shopPad.PaddingLeft, shopPad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6)
	shopPad.Parent = shop
	local shopTitle = text(shop, UDim2.fromOffset(248, 26), UDim2.new())
	shopTitle.Text, shopTitle.TextColor3, shopTitle.LayoutOrder = "HERO SHOP", Color3.fromRGB(60, 230, 130), 0
	local chance = text(shop, UDim2.fromOffset(248, 20), UDim2.new())
	chance.LayoutOrder = 1
	local shopButtons: { [string]: TextButton } = {}
	for id, def in Config.Heroes :: any do
		if def.Abilities and typeof(def.Unlock) == "number" then
			local b = Instance.new("TextButton")
			b.Size, b.TextScaled, b.TextSize, b.Font, b.LayoutOrder = UDim2.fromOffset(248, 30), false, 17, Enum.Font.GothamBold, 10 + def.Unlock // 100
			round(b, 8)
			b.TextColor3, b.BackgroundColor3 = Color3.new(1, 1, 1), Color3.fromRGB(40, 40, 60)
			b.Parent = shop
			b.Activated:Connect(function() if not owned[id] then NetWorkEvents.Shop.BuyHero:FireServer(id) end end)
			shopButtons[id] = b
		end
	end
	-- daily trial tickets + quests (server: EconomyService). Progress comes from saved data; the day check hides yesterday's.
	local trials = text(shop, UDim2.fromOffset(248, 20), UDim2.new())
	trials.LayoutOrder = 100
	local questsTitle = text(shop, UDim2.fromOffset(248, 22), UDim2.new())
	questsTitle.Text, questsTitle.TextColor3, questsTitle.LayoutOrder = "DAILY QUESTS", Color3.fromRGB(60, 230, 130), 101
	local questLines: { TextLabel } = {}
	for i, q in Config.Economy.Quests do
		local l = text(shop, UDim2.fromOffset(248, 18), UDim2.new())
		l.LayoutOrder, l.TextXAlignment, l.TextScaled, l.TextSize = 101 + i, Enum.TextXAlignment.Left, false, 13
		questLines[i] = l
	end
	-- sound toggles (session only): mute the music / the sound effects (SoundGroups made by Sfx)
	for i, g in { { "Music", 0.6 }, { "Sfx", 0.8 } } do
		local name, on = g[1] :: string, g[2] :: number
		local b = Instance.new("TextButton")
		b.Size, b.TextScaled, b.TextSize, b.Font, b.LayoutOrder = UDim2.fromOffset(248, 26), false, 15, Enum.Font.GothamBold, 200 + i
		b.TextColor3, b.BackgroundColor3 = Color3.new(1, 1, 1), Color3.fromRGB(40, 40, 60)
		round(b, 8)
		local label = if name == "Music" then "MUSIC" else "SOUNDS"
		local function show()
			local grp = game:GetService("SoundService"):FindFirstChild(name)
			local isOn = not grp or (grp :: SoundGroup).Volume > 0
			b.Text = `{label}: {if isOn then "ON" else "OFF"}`
			b.BackgroundColor3 = if isOn then Color3.fromRGB(40, 90, 60) else Color3.fromRGB(70, 40, 40)
		end
		b.Activated:Connect(function()
			local grp = game:GetService("SoundService"):FindFirstChild(name)
			if grp and grp:IsA("SoundGroup") then grp.Volume = if grp.Volume > 0 then 0 else on end
			show()
		end)
		show()
		b.Parent = shop
	end
	local daily: any = nil
	-- end-of-round earnings (RoundEarned, set by EconomyService) under the result banner
	local earned = text(gui, UDim2.fromOffset(360, 34), UDim2.fromScale(0.5, 0.3), Vector2.new(0.5, -1.4))
	earned.TextColor3, earned.Visible = Color3.fromRGB(255, 215, 90), false
	-- saved Cash (PlayerData): its client side blocks until the data arrives, so it is required in its own thread
	-- kill feed (top right, under Cash): newest first, 5 lines, each fades after 6 s; Doom side green, Survivors blue
	local feed = frame(gui, UDim2.fromOffset(360, 0), UDim2.new(1, -12, 0, 46), Color3.new())
	feed.AnchorPoint, feed.BackgroundTransparency, feed.AutomaticSize = Vector2.new(1, 0), 1, Enum.AutomaticSize.Y
	local feedList = Instance.new("UIListLayout")
	feedList.SortOrder, feedList.HorizontalAlignment, feedList.Padding, feedList.Parent = Enum.SortOrder.LayoutOrder, Enum.HorizontalAlignment.Right, UDim.new(0, 4), feed
	local feedN = 0
	local function side(team: string): string return if team == "Doom" or team == "Bot" then "#5AFF82" elseif team == "Survivor" then "#7CC8FF" else "#FFFFFF" end
	local function clean(s: string): string return (s:gsub("[<>&\"']", "")) end
	NetWorkEvents.Round.Feed.OnClientEvent:Connect(function(killer: string, kTeam: string, victim: string, vTeam: string)
		feedN += 1
		local l = Instance.new("TextLabel")
		l.AutomaticSize, l.Size, l.LayoutOrder, l.RichText = Enum.AutomaticSize.X, UDim2.fromOffset(0, 24), -feedN, true
		l.BackgroundColor3, l.BackgroundTransparency, l.TextColor3, l.Font, l.TextSize = Color3.fromRGB(20, 18, 28), 0.3, Color3.new(1, 1, 1), Enum.Font.GothamBold, 16
		local v = `<font color="{side(vTeam)}">{clean(victim)}</font>`
		l.Text = if killer ~= "" then `<font color="{side(kTeam)}">{clean(killer)}</font>  💀  {v}` else `💀  {v}`
		round(l, 8)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0, 10), UDim.new(0, 10), l
		l.Parent = feed
		local kids = feed:GetChildren()
		if #kids > 6 then -- 5 labels + the layout: drop the oldest
			local oldest: TextLabel? = nil
			for _, c in kids do if c:IsA("TextLabel") and (not oldest or c.LayoutOrder > oldest.LayoutOrder) then oldest = c end end
			if oldest then oldest:Destroy() end
		end
		task.delay(6, function()
			if not l.Parent then return end
			local fade = TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 })
			fade.Completed:Once(function() l:Destroy() end)
			fade:Play()
		end)
	end)
	local cash = text(gui, UDim2.fromOffset(170, 26), UDim2.new(1, -12, 0, 12), Vector2.new(1, 0))
	cash.TextXAlignment, cash.TextColor3, cash.Text = Enum.TextXAlignment.Right, Color3.fromRGB(255, 215, 90), "CASH ..."
	task.spawn(function()
		local d = require(ReplicatedStorage.Modules.Shared.PlayerData).client
		local function show(v: number) cashNow = v; cash.Text = `CASH {math.floor(v)}` end
		show(d.Cash())
		d.Cash.Changed(function(v: number) show(v) end)
		local function own(t: { [string]: boolean }) owned = table.clone(t) end
		own(d.OwnedHeroes())
		d.OwnedHeroes.Changed(function(t: { [string]: boolean }) own(t) end)
		daily = d.Daily
	end)
	gui.Parent = player:WaitForChild("PlayerGui")

	NetWorkEvents.Round.Result.OnClientEvent:Connect(function(winner: string)
		big.Text = if workspace:GetAttribute("Tutorial") then "YOU DEFEATED THE SURVIVORS" -- GDD 18: no "tutorial complete" screen
			elseif winner == "Survivors" then "SURVIVORS WIN" elseif winner == "Doom" then "DOOM WINS" else "DRAW"
		big.TextColor3 = if winner == "Survivors" then Color3.fromRGB(124, 200, 255) elseif winner == "Doom" then Color3.fromRGB(90, 255, 130) else Color3.new(1, 1, 1)
	end)

	-- top-centre column under the round timer (GamePlayGui.Timer, placed by screen scale): phase banner, Doom bar, hero picker
	local pg = player:WaitForChild("PlayerGui")
	local function stackTop()
		local gp = pg:FindFirstChild("GamePlayGui")
		local timer = gp and gp:FindFirstChild("Timer")
		if not (timer and timer:IsA("GuiObject")) then return end
		if not timer:GetAttribute("Styled") then -- match the HUD: dark rounded box, white bold digits, ":" separator (the design files stay as they are)
			timer:SetAttribute("Styled", true)
			timer.BackgroundColor3, timer.BackgroundTransparency = Color3.fromRGB(20, 18, 28), 0.35
			local corner = Instance.new("UICorner")
			corner.CornerRadius, corner.Parent = UDim.new(0, 10), timer
			for _, d in timer:GetDescendants() do
				if d:IsA("TextLabel") then d.TextColor3, d.Font = Color3.new(1, 1, 1), Enum.Font.GothamBold end
			end
			local sep = timer:FindFirstChild("Seperator")
			if sep and sep:IsA("Frame") then
				sep.BackgroundTransparency = 1
				local colon = Instance.new("TextLabel")
				colon.Size, colon.BackgroundTransparency, colon.Text, colon.TextScaled = UDim2.fromScale(1, 0.8), 1, ":", true
				colon.Position, colon.TextColor3, colon.Font, colon.Parent = UDim2.fromScale(0, 0.06), Color3.new(1, 1, 1), Enum.Font.GothamBold, sep
			end
		end
		local y = timer.AbsolutePosition.Y + timer.AbsoluteSize.Y + 6 -- absolute (inset) space
		local bannerGui = pg:FindFirstChild("RoundBanner")
		local banner = bannerGui and bannerGui:FindFirstChild("Banner")
		if banner and banner:IsA("GuiObject") and bannerGui:IsA("ScreenGui") then
			banner.Position = UDim2.new(0.5, -150, 0, y - bannerGui.AbsolutePosition.Y)
			y += banner.AbsoluteSize.Y + 6
		end
		bossBar.Position = UDim2.new(0.5, -210, 0, y - gui.AbsolutePosition.Y)
		if bossBar.Visible then y += bossBar.AbsoluteSize.Y + 10 end
		picker.Position = UDim2.new(0.5, -95, 0, y - gui.AbsolutePosition.Y)
	end
	RunService.RenderStepped:Connect(function()
		stackTop()
		local phase = workspace:GetAttribute("Phase")
		local role = player:GetAttribute("Role")
		picker.Visible = phase == "Prep" and role == "Soldier"
		local trialsLeft = (player:GetAttribute("TrialsLeft") :: number?) or 0
		for id, b in pickButtons do
			local def = (Config.Heroes :: any)[id]
			b.Text = if owned[id] then def.Name elseif trialsLeft > 0 then `{def.Name} - TRIAL ({trialsLeft} left)` else `{def.Name} - LOCKED`
			b.TextColor3 = if owned[id] then Color3.new(1, 1, 1) elseif trialsLeft > 0 then Color3.fromRGB(255, 215, 90) else Color3.fromRGB(130, 130, 140)
			b.BackgroundColor3 = if player:GetAttribute("HeroPick") == id then Color3.fromRGB(60, 150, 80) else Color3.fromRGB(40, 40, 60)
		end
		shop.Visible = role == "Lobby"
		if shop.Visible then
			local dc = player:GetAttribute("DoomChance")
			chance.Text = if typeof(dc) == "number" then `DOOM CHANCE NEXT ROUND {dc}%` else "DOOM: NEEDS 2+ PLAYERS"
			for id, b in shopButtons do
				local def = (Config.Heroes :: any)[id]
				b.Text = if owned[id] then `{def.Name} - OWNED` else `{def.Name} - {def.Unlock}`
				b.BackgroundColor3 = if owned[id] then Color3.fromRGB(40, 90, 60) elseif cashNow >= def.Unlock then Color3.fromRGB(70, 60, 120) else Color3.fromRGB(40, 40, 50)
			end
			trials.Text = `{trialsLeft} HERO TRIALS LEFT TODAY`
			local fresh = daily and daily.Day() == os.time() // 86400
			local progress = if fresh then daily.Progress() else {}
			for i, q in Config.Economy.Quests do
				local v = progress[q.Id] or 0
				questLines[i].Text = `{if v >= q.Goal then "[x]" else "[ ]"} {q.Text}  {math.floor(v)}/{q.Goal}  +{q.Reward}`
				questLines[i].TextColor3 = if v >= q.Goal then Color3.fromRGB(110, 200, 120) else Color3.new(1, 1, 1)
			end
		end
		local re = player:GetAttribute("RoundEarned")
		earned.Visible = (phase == "Resolution" or phase == "Rewards") and typeof(re) == "number"
		if earned.Visible then earned.Text = `+{re} CASH THIS ROUND` end
		local ch = player.Character
		local seq = ch and ch:GetAttribute("SenseSeq")
		if seq ~= senseSeq then
			senseSeq = seq
			if seq ~= nil then senseUntil = os.clock() + Config.Heroes.Spider.Sense.Seconds end
		end
		sense.Visible = os.clock() < senseUntil and ch ~= nil
		local cam = workspace.CurrentCamera
		local sdir = ch and ch:GetAttribute("SenseDir")
		if sense.Visible and cam and typeof(sdir) == "Vector3" then
			local rel = cam.CFrame:VectorToObjectSpace(sdir)
			local a = math.atan2(rel.X, -rel.Z) -- 0 = ahead, positive = right
			sense.Position = UDim2.new(0.5, math.sin(a) * 260, 0.5, -math.cos(a) * 160)
			sense.Text = `!! {string.upper(tostring(ch and ch:GetAttribute("SenseKind") or ""))}`
		end
		local leapAt, boulderAt = ch and ch:GetAttribute("LocalLeapStart"), ch and ch:GetAttribute("LocalBoulderStart") -- Hulk's charge meter (Gamma Leap / Boulder Throw)
		local chargeAt, chargeMax = if typeof(leapAt) == "number" then leapAt elseif typeof(boulderAt) == "number" then boulderAt else nil, if typeof(leapAt) == "number" then Config.Heroes.Hulk.Leap.MaxCharge else Config.Heroes.Hulk.Boulder.MaxCharge
		leapBar.Visible = chargeAt ~= nil
		if chargeAt then leapFill.Size = UDim2.fromScale(math.clamp((workspace:GetServerTimeNow() - chargeAt) / chargeMax, 0, 1), 1) end
		local hp, max = attr(ch, "Hp", 0), attr(ch, "MaxHp", 1)
		setMine(math.clamp(hp / max, 0, 1))
		myLabel.Text = `HP {math.ceil(hp)}/{math.ceil(max)}`
		local fighting = role ~= "Lobby" and role ~= nil -- the lobby shows no combat HUD
		;(myFill.Parent :: GuiObject).Visible, ammo.Visible, kit.Visible = fighting, fighting, fighting
		local sh, shMax = attr(ch, "Shield", 0), attr(ch, "ShieldMax", 0)
		shieldFill.Parent.Visible = shMax > 0
		shieldFill.Size = UDim2.fromScale(math.clamp(sh / math.max(shMax, 1), 0, 1), 1)
		shieldLabel.Text = `SHIELD {math.ceil(sh)}`
		local bleed = ch and ch:GetAttribute("Bleed")
		bleedLabel.Text = (if bleed then `BLEEDING ({bleed})` else "") .. (if ch and ch:GetAttribute("Arm") then " ARM" else "") .. (if ch and ch:GetAttribute("Leg") then " LEG" else "")
		cross.Visible = hp > 0

		fuelFill.Parent.Visible, overFill.Parent.Visible = role == "Doom", role == "Doom"
		if role == "Doom" then
			local fuel, over = attr(ch, "Fuel", 0), attr(ch, "Overload", 0)
			local overOn = attr(ch, "OverloadUntil", 0) > workspace:GetServerTimeNow()
			fuelFill.Size = UDim2.fromScale(math.clamp(fuel / Config.Doom.Fuel.Max, 0, 1), 1)
			fuelLabel.Text = `FUEL {math.ceil(fuel)}  {ch and ch:GetAttribute("Mode") or "Walk"}`
			overFill.Size = UDim2.fromScale(if overOn then 1 else math.clamp(over / Config.Doom.Overload.Max, 0, 1), 1)
			overLabel.Text = if overOn then "OVERLOAD ACTIVE" elseif over >= Config.Doom.Overload.Max then "OVERLOAD READY (V)" else `OVERLOAD {math.floor(over)}`
			ammo.Text = ""
			kit.Text = `Q Laser {cd(ch, "CdLaser")} · E Blast {cd(ch, "CdBlast")} · R Chains {cd(ch, "CdChains")} · T Shield {cd(ch, "CdShield")} · Z X-ray {cd(ch, "CdXRay")} · hold Shift run · double-tap jump fly`
		elseif role == "Doombot" then
			ammo.Text = ""
			kit.Text = `LMB Shoot · Shift Dash {cd(ch, "CdDash")} · double-tap jump hover · Z X-ray {cd(ch, "CdXRay")} · hold E Heal {cd(ch, "CdHeal")}`
		else
			local reloading = ch and ch:GetAttribute("Reloading")
			ammo.Text = if reloading then "RELOADING..." else `{attr(ch, "Ammo", 0)}/{Config.Soldier.Rifle.Mag}`
			local hero = ch and ch:GetAttribute("Hero")
			local def = if typeof(hero) == "string" then (Config.Heroes :: any)[hero] else nil
			if def and def.Abilities then -- a hero: M1 + abilities + ultimate, none of the Soldier kit (rifle, grenade, slide, sprint, medical)
				ammo.Text = ""
				local parts = {}
				local buster = ch ~= nil and ch:GetAttribute("BusterUntil") ~= nil and def.BusterAbilities ~= nil -- Iron Man's Hulkbuster swaps the whole kit
				for i, name in (if buster then def.BusterAbilities else def.Abilities) do parts[i] = `{i} {name} {if i == 2 and ch and ch:GetAttribute("ShieldAway") then "AWAY" else cd(ch, (if buster then "CdB" else "Cd") .. i)}` end
				local blockLeft = (if ch then attr(ch, "BlockUntil", 0) else 0) - workspace:GetServerTimeNow()
				kit.Text = `{def.Name}{if blockLeft > 0 then `  [BLOCKING {string.format("%.1f", blockLeft)}s]` else ""}: LMB {if buster then def.BusterM1 else def.M1} · ` .. table.concat(parts, " · ") .. ` · V {def.Ult} {math.floor(attr(ch, "UltCharge", 0))}%{heroExtra(ch)}`
			else
				kit.Text = `R reload · Q grenade x{attr(ch, "Charges", 0)} · hold Shift sprint · hold C slide · H medkit x{attr(ch, "Medkits", 0)} · B bandage x{attr(ch, "Bandages", 0)} · hold F revive`
			end
		end

		local doom = CollectionService:GetTagged("DoomUnit")[1]
		local dhp, dmax = attr(doom, "Hp", 0), attr(doom, "MaxHp", 1)
		bossBar.Visible = doom ~= nil and phase == "Combat"
		setBoss(math.clamp(dhp / dmax, 0, 1))
		bossLabel.Text = `DOOM {math.ceil(dhp)}`
		local dsMax = attr(doom, "ShieldMax", 0)
		bossShield.Visible = dsMax > 0
		bossShield.Size = UDim2.fromScale(math.clamp(attr(doom, "Shield", 0) / math.max(dsMax, 1), 0, 1), 0.25)

		if phase ~= "Resolution" and phase ~= "Rewards" then
			local convertAt = player:GetAttribute("ConvertAt")
			local downedUntil, reviving, healing = ch and ch:GetAttribute("DownedUntil"), ch and ch:GetAttribute("ReviveProgress"), ch and ch:GetAttribute("HealProgress")
			big.Text = if phase == "Combat" and typeof(convertAt) == "number" then `{if role == "Doombot" then "REBUILDING" else "CONVERTING TO DOOMBOT"} IN {math.max(0, math.ceil(convertAt - workspace:GetServerTimeNow()))}s`
				elseif phase == "Combat" and typeof(downedUntil) == "number" then `DOWNED  {math.max(0, math.ceil(downedUntil - workspace:GetServerTimeNow()))}s  (a teammate can revive you)`
				elseif phase == "Combat" and typeof(reviving) == "number" then `REVIVING {math.floor(reviving * 100)}%`
				elseif phase == "Combat" and typeof(healing) == "number" then `HEALING {math.floor(healing * 100)}%`
				elseif phase == "Combat" and hp <= 0 and ch then "ELIMINATED"
				elseif phase == "Combat" and os.clock() - combatAt < 2.2 and role ~= "Lobby" then (if role == "Doom" then "HUNT THEM DOWN" else "SURVIVE!")
				elseif phase == "Prep" and role ~= "Soldier" then "PREPARE" else "" -- Soldiers get the hero picker there instead
			big.TextColor3 = if big.Text == "HUNT THEM DOWN" then Color3.fromRGB(90, 255, 130) elseif big.Text == "SURVIVE!" then Color3.fromRGB(124, 200, 255) else Color3.new(1, 1, 1)
		end
	end)
end

return Hud
