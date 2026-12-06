--!strict
-- Studio-only test panel. Click "ADMIN" (or press F2) to open. Buttons just send commands to AdminService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)

local AdminPanel = {}

local SECTIONS: { { string | { { string } } } } = {
	{ "Round", { { "Lobby", "phase", "Lobby" }, { "Prep", "phase", "Prep" }, { "Combat", "phase", "Combat" }, { "Resolution", "phase", "Resolution" },
		{ "Survivors win", "win", "Survivors" }, { "Doom wins", "win", "Doom" }, { "Draw", "win", "Draw" }, { "Fast rounds (toggle)", "fast", "" }, { "Round cannot end (toggle)", "noend", "" }, { "Run first-time tutorial", "tutorial", "" } } },
	{ "Role", { { "Be Soldier", "role", "Soldier" }, { "Be Doom", "role", "Doom" } } },
	{ "Health", { { "Full heal", "heal", "" }, { "HP = 10", "hp", "10" }, { "Kill me", "kill", "" }, { "God mode (toggle)", "god", "" },
		{ "Light bleed", "bleed", "Light" }, { "Moderate bleed", "bleed", "Moderate" }, { "Severe bleed", "bleed", "Severe" }, { "Stop bleeding", "treat", "" },
		{ "Injure arm", "injure", "Arm" }, { "Injure leg", "injure", "Leg" }, { "Refill ammo + grenades", "ammo", "" }, { "+5000 Cash", "cash", "5000" } } },
	{ "Opponents", { { "Spawn 3 AI soldiers", "ai", "3" }, { "Spawn dummy Doom", "dummy", "" }, { "Spawn 3 Doombots", "doombots", "3" }, { "Clear test bots", "clearbots", "" } } },
	{ "World", { { "Show hitboxes + rays (toggle)", "hitboxes", "" }, { "Reset castle", "voxels", "" }, { "Doom: full fuel+Overload, no cooldowns", "cooldowns", "" }, { "TP center", "tp", "center" }, { "TP survivor spawn", "tp", "survivor" }, { "TP Doom spawn", "tp", "doom" }, { "TP lobby", "tp", "lobby" } } },
}

function AdminPanel.Start()
	if not RunService:IsStudio() then return end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "AdminPanel", false
	local toggle = Instance.new("TextButton")
	toggle.Size, toggle.Position, toggle.Text = UDim2.fromOffset(70, 26), UDim2.new(0, 8, 0, 8), "ADMIN" -- top-left corner, clear of the lobby shop
	toggle.BackgroundColor3, toggle.TextColor3 = Color3.fromRGB(120, 30, 30), Color3.new(1, 1, 1)
	toggle.Parent = gui
	local panel = Instance.new("ScrollingFrame")
	panel.Size, panel.Position, panel.Visible = UDim2.fromOffset(220, 420), UDim2.new(0, 8, 0, 40), false
	panel.BackgroundColor3, panel.BackgroundTransparency, panel.CanvasSize = Color3.new(0, 0, 0), 0.3, UDim2.new()
	panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
	panel.Parent = gui
	local list = Instance.new("UIListLayout")
	list.Padding, list.Parent = UDim.new(0, 2), panel

	for _, sec in SECTIONS do
		local h = Instance.new("TextLabel")
		h.Size, h.Text, h.BackgroundTransparency, h.TextColor3 = UDim2.new(1, 0, 0, 18), `-- {sec[1]} --`, 1, Color3.fromRGB(255, 200, 80)
		h.Parent = panel
		for _, b in sec[2] :: { { string } } do
			local btn = Instance.new("TextButton")
			btn.Size, btn.Text, btn.TextSize = UDim2.new(1, -6, 0, 22), b[1], 14
			btn.BackgroundColor3, btn.TextColor3 = Color3.fromRGB(45, 45, 55), Color3.new(1, 1, 1)
			btn.Parent = panel
			btn.Activated:Connect(function() NetWorkEvents.Debug.Admin:FireServer(b[2], b[3]) end)
		end
	end

	-- Test hook: a server script can drive the panel by setting workspace attribute AdminCmd to "cmd|arg#n".
	workspace:GetAttributeChangedSignal("AdminCmd"):Connect(function()
		local v = workspace:GetAttribute("AdminCmd")
		local cmd, arg
		if type(v) == "string" then cmd, arg = string.match(v, "^(%w+)|?(.*)#%d+$") end
		if cmd then NetWorkEvents.Debug.Admin:FireServer(cmd, arg or "") end
	end)

	toggle.Activated:Connect(function() panel.Visible = not panel.Visible end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F2 then panel.Visible = not panel.Visible end
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return AdminPanel
