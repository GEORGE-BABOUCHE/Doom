--!strict
-- Placeholder HUD from plain Frames, all read from replicated attributes (character: Hp/MaxHp/Shield/Bleed/Ammo/Charges,
-- Doom character: Cd*, player: Role, workspace: Phase).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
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

local function bar(parent: Instance, size: UDim2, pos: UDim2, fillColor: Color3): (Frame, TextLabel)
	local bg = frame(parent, size, pos, Color3.fromRGB(25, 25, 25))
	local fill = frame(bg, UDim2.fromScale(1, 1), UDim2.new(), fillColor)
	return fill, text(bg, UDim2.fromScale(1, 1), UDim2.new())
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
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "Hud", false, true
	local myFill, myLabel = bar(gui, UDim2.fromOffset(260, 26), UDim2.new(0, 16, 1, -46), Color3.fromRGB(60, 190, 80))
	local shieldFill, shieldLabel = bar(gui, UDim2.fromOffset(260, 14), UDim2.new(0, 16, 1, -66), Color3.fromRGB(80, 160, 255))
	local bleedLabel = text(gui, UDim2.fromOffset(260, 20), UDim2.new(0, 16, 1, -90))
	bleedLabel.TextColor3 = Color3.fromRGB(255, 90, 90)
	local fuelFill, fuelLabel = bar(gui, UDim2.fromOffset(260, 14), UDim2.new(0, 16, 1, -112), Color3.fromRGB(255, 170, 40))
	local overFill, overLabel = bar(gui, UDim2.fromOffset(260, 14), UDim2.new(0, 16, 1, -132), Color3.fromRGB(190, 70, 255))
	local ammo = text(gui, UDim2.fromOffset(200, 34), UDim2.new(1, -216, 1, -90))
	ammo.TextXAlignment = Enum.TextXAlignment.Right
	local kit = text(gui, UDim2.fromOffset(520, 24), UDim2.new(1, -536, 1, -50))
	kit.TextXAlignment = Enum.TextXAlignment.Right
	local bossBar = frame(gui, UDim2.fromOffset(420, 22), UDim2.new(0.5, -210, 0, 40), Color3.new())
	bossBar.BackgroundTransparency = 1
	local bossFill, bossLabel = bar(bossBar, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(150, 40, 190))
	local bossShield = frame(bossBar, UDim2.fromScale(1, 0.25), UDim2.fromScale(0, 1), Color3.fromRGB(80, 160, 255))
	local cross = frame(gui, UDim2.fromOffset(6, 6), UDim2.new(0.5, -3, 0.5, -3), Color3.new(1, 1, 1))
	local big = text(gui, UDim2.fromOffset(700, 90), UDim2.fromScale(0.5, 0.3), Vector2.new(0.5, 0.5))
	big.TextStrokeTransparency = 0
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
			b.Size, b.Text, b.TextScaled, b.Font = UDim2.fromOffset(190, 34), def.Name, true, Enum.Font.GothamBold
			b.TextColor3, b.BackgroundColor3 = Color3.new(1, 1, 1), Color3.fromRGB(40, 40, 60)
			b.Parent = picker
			b.Activated:Connect(function() NetWorkEvents.Hero.Pick:FireServer(if player:GetAttribute("HeroPick") == id then "" else id) end)
			pickButtons[id] = b
		end
	end
	gui.Parent = player:WaitForChild("PlayerGui")

	NetWorkEvents.Round.Result.OnClientEvent:Connect(function(winner: string)
		big.Text = if winner == "Survivors" then "SURVIVORS WIN" elseif winner == "Doom" then "DOOM WINS" else "DRAW"
		big.TextColor3 = if winner == "Survivors" then Color3.fromRGB(90, 220, 110) elseif winner == "Doom" then Color3.fromRGB(190, 90, 240) else Color3.new(1, 1, 1)
	end)

	RunService.RenderStepped:Connect(function()
		local phase = workspace:GetAttribute("Phase")
		local role = player:GetAttribute("Role")
		picker.Visible = phase == "Prep" and role == "Soldier"
		for id, b in pickButtons do b.BackgroundColor3 = if player:GetAttribute("HeroPick") == id then Color3.fromRGB(60, 150, 80) else Color3.fromRGB(40, 40, 60) end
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
		local leapAt, boulderAt = ch and ch:GetAttribute("LeapStart"), ch and ch:GetAttribute("BoulderStart") -- Hulk's charge meter (Gamma Leap / Boulder Throw)
		local chargeAt, chargeMax = if typeof(leapAt) == "number" then leapAt elseif typeof(boulderAt) == "number" then boulderAt else nil, if typeof(leapAt) == "number" then Config.Heroes.Hulk.Leap.MaxCharge else Config.Heroes.Hulk.Boulder.MaxCharge
		leapBar.Visible = chargeAt ~= nil
		if chargeAt then leapFill.Size = UDim2.fromScale(math.clamp((workspace:GetServerTimeNow() - chargeAt) / chargeMax, 0, 1), 1) end
		local hp, max = attr(ch, "Hp", 0), attr(ch, "MaxHp", 1)
		myFill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
		myLabel.Text = `HP {math.ceil(hp)}/{math.ceil(max)}`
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
		bossFill.Size = UDim2.fromScale(math.clamp(dhp / dmax, 0, 1), 1)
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
				elseif phase == "Combat" and hp <= 0 and ch then "ELIMINATED" elseif phase == "Prep" then "PREPARE" else ""
			big.TextColor3 = Color3.new(1, 1, 1)
		end
	end)
end

return Hud
