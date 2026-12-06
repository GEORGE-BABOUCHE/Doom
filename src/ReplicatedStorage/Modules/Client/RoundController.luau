--!strict
-- Minimal banner: phase | role | result.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Replica = require(ReplicatedStorage.Packages.Replica).Client
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Config = require(ReplicatedStorage.Modules.Shared.Config)

local RoundController = {}
local player = Players.LocalPlayer

function RoundController.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "RoundBanner", false, true
	local label = Instance.new("TextLabel")
	label.Name, label.Size, label.Position = "Banner", UDim2.fromOffset(300, 24), UDim2.new(0.5, -150, 0, 116) -- Hud stacks it under the round timer
	label.BackgroundColor3, label.BackgroundTransparency, label.TextColor3, label.TextScaled = Color3.fromRGB(20, 18, 28), 0.35, Color3.new(1, 1, 1), true
	label.Font = Enum.Font.GothamBold
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 8), label
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.Parent = UDim.new(0, 3), UDim.new(0, 3), label
	label.Parent, gui.Parent = gui, player:WaitForChild("PlayerGui")

	local phase, result = "Lobby", ""
	local function refresh()
		local role = player:GetAttribute("Role") or "-"
		local hero = player:GetAttribute("HeroPick")
		local def = if role == "Soldier" and typeof(hero) == "string" then (Config.Heroes :: any)[hero] else nil
		local who = if def then def.Name elseif role == "Lobby" then (if phase == "Lobby" then "waiting" else "spectating") else role
		label.Text = string.upper(`{phase} · {who} {result}`)
	end
	Replica.OnNew("GameServiceData", function(r)
		phase = r.Data.state
		refresh()
		r:OnSet({ "state" }, function(new) phase = new; result = ""; refresh() end)
	end)
	player:GetAttributeChangedSignal("Role"):Connect(refresh)
	player:GetAttributeChangedSignal("HeroPick"):Connect(refresh)
	NetWorkEvents.Round.Result.OnClientEvent:Connect(function(winner: string)
		result = `-> {winner}`
		refresh()
	end)
end

return RoundController
