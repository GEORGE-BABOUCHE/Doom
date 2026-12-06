--!strict
-- On-screen buttons for touch devices (phones/tablets). Each button is bound to the same InputAction as the keyboard
-- and gamepad (see Inputs), so the controllers never care which device is used. Only the buttons of the current
-- role are shown. Movement, camera and Jump are Roblox's default touch controls.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Inputs = require(script.Parent.Inputs)
local Config = require(game:GetService("ReplicatedStorage").Modules.Shared.Config)

local TouchControls = {}
local player = Players.LocalPlayer

-- Layout in a 3-column grid from the bottom-right corner (row 0 = lowest). Order matters for the look only.
local SOLDIER_ORDER = { "Fire", "Slide", "Throw", "Reload", "Sprint", "Revive", "Medkit", "Bandage" }
local DOOM_ORDER = { "Punch", "Run", "Descend", "Laser", "Blast", "Chains", "Shield", "XRay", "Overload" }
local HERO_ORDER = { "Attack", "Ab1", "Ab2", "Ab3", "Ab4", "Ult", "Down" }
local BOT_ORDER = { "Shoot", "Dash", "XRay", "Heal", "Down" }
local SIZE, GAP = 62, 8

local function build(parent: ScreenGui, prefix: string, order: { string }, defs: { [string]: { label: string } }, actions: Inputs.Actions, colOffset: number?): { GuiButton }
	local out = {}
	for i, intent in order do
		local def = defs[intent]
		local action = actions[prefix .. intent]
		if def and action then
			local col, row = (i - 1) % 3 + (colOffset or 0), (i - 1) // 3
			local b = Instance.new("TextButton")
			b.Name = prefix .. intent
			b.Size = UDim2.fromOffset(SIZE, SIZE)
			b.AnchorPoint = Vector2.new(1, 1)
			b.Position = UDim2.new(1, -16 - col * (SIZE + GAP), 1, -120 - row * (SIZE + GAP))
			b.BackgroundColor3, b.BackgroundTransparency = Color3.fromRGB(30, 30, 40), 0.35
			b.Text, b.TextScaled, b.TextColor3, b.Font = def.label, true, Color3.new(1, 1, 1), Enum.Font.GothamBold
			b.AutoButtonColor, b.Visible = true, false
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = b
			b.Parent = parent
			Inputs.bindButton(action, b) -- live button in PlayerGui, bound at runtime
			table.insert(out, b)
		end
	end
	return out
end

function TouchControls.Start()
	if not UserInputService.TouchEnabled then return end
	local actions = Inputs.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "TouchControls", false
	gui.Parent = player:WaitForChild("PlayerGui")
	local soldier = build(gui, "Soldier", SOLDIER_ORDER, Inputs.Soldier, actions)
	local doom = build(gui, "Doom", DOOM_ORDER, Inputs.Doom, actions)
	local bot = build(gui, "Bot", BOT_ORDER, Inputs.Bot, actions)
	local hero = build(gui, "Hero", HERO_ORDER, Inputs.Hero, actions) -- heroes replace the Soldier buttons
	local function refresh()
		local role = player:GetAttribute("Role")
		local isHero = player:GetAttribute("HeroPick") ~= nil
		for _, b in soldier do b.Visible = role ~= "Doom" and role ~= "Doombot" and not isHero end
		for _, b in doom do b.Visible = role == "Doom" end
		for _, b in bot do b.Visible = role == "Doombot" end
		local def = (Config.Heroes :: any)[player:GetAttribute("HeroPick")]
		for _, b in hero do -- hide ability buttons the hero does not have (Iron Man has 3)
			local n = tonumber(string.match(b.Name, "Ab(%d)$"))
			if b.Name == "HeroDown" then b.Visible = role == "Soldier" and player:GetAttribute("HeroPick") == "Iron" continue end -- only Iron Man flies
			b.Visible = role == "Soldier" and def ~= nil and (n == nil or def.Abilities[n] ~= nil or (def.BusterAbilities ~= nil and def.BusterAbilities[n] ~= nil))
		end
	end
	player:GetAttributeChangedSignal("Role"):Connect(refresh)
	player:GetAttributeChangedSignal("HeroPick"):Connect(refresh)
	refresh()
end

return TouchControls
