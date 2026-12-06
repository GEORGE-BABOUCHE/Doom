--!strict
-- GDD 18 tutorial prompts (workspace attribute Tutorial, set by TutorialService): Config.Tutorial.Prompts fire at their time
-- after Combat starts, show the key for the device in use, and hide after PromptSeconds or when the action is used.
-- A prompt never shows if its action was already used (the player discovered it). Silent failure is fine (GDD).
-- shortcut: prompts sit at the bottom centre, not next to the input; move them near the touch buttons if mobile tests ask for it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local Inputs = require(script.Parent.Inputs)

local TutorialPrompts = {}

-- Key name for the device last used: touch = the on-screen button's label, gamepad = button name, else keyboard/mouse.
local function keyFor(action: string): string
	local def = (Inputs.Doom :: any)[action]
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then return def.label end
	if last.Name:find("Gamepad") and def.pad then return (def.pad.Name:gsub("^Button", "")) end
	local k = def.kb.Name
	return if k == "MouseLeftButton" then "Click" elseif k == "LeftShift" then "Shift" elseif k == "LeftControl" then "Ctrl" else k
end

function TutorialPrompts.Start()
	local player = Players.LocalPlayer
	local actions = Inputs.Start()
	local used: { [string]: boolean } = {}
	for _, p in Config.Tutorial.Prompts do
		local a = actions["Doom" .. p.Action]
		if a then a.Pressed:Connect(function() used[p.Action] = true end) end
	end

	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "TutorialPrompts", false
	local label = Instance.new("TextLabel")
	label.Size, label.Position, label.AnchorPoint = UDim2.fromOffset(460, 44), UDim2.new(0.5, 0, 0.78, 0), Vector2.new(0.5, 0.5)
	label.BackgroundColor3, label.BackgroundTransparency, label.TextColor3 = Color3.fromRGB(20, 18, 28), 0.3, Color3.fromRGB(120, 255, 160)
	label.Font, label.TextScaled, label.Visible, label.Parent = Enum.Font.GothamBold, true, false, gui
	Instance.new("UICorner").Parent = label
	gui.Parent = player:WaitForChild("PlayerGui")

	local run, started = 0, false -- run bumps on every phase change so an old timeline stops
	local function check() -- Phase and Tutorial change in the same server frame and may replicate in either order
		if started or workspace:GetAttribute("Phase") ~= "Combat" or not workspace:GetAttribute("Tutorial") then return end
		started = true
		local mine, start = run, os.clock()
		task.spawn(function()
			for _, p in Config.Tutorial.Prompts do
				task.wait(math.max(0, p.At - (os.clock() - start)))
				if run ~= mine then return end
				if used[p.Action] or player:GetAttribute("Role") ~= "Doom" then continue end
				label.Text = (p.Text:gsub("{key}", `[{keyFor(p.Action)}]`))
				label.Visible = true
				local shownAt = os.clock()
				while run == mine and not used[p.Action] and os.clock() - shownAt < Config.Tutorial.PromptSeconds do task.wait(0.1) end
				label.Visible = false
			end
		end)
	end
	workspace:GetAttributeChangedSignal("Phase"):Connect(function()
		run += 1
		started = false
		label.Visible = false
		check()
	end)
	workspace:GetAttributeChangedSignal("Tutorial"):Connect(check)
end

return TutorialPrompts
