--!strict
-- Minimal banner: phase | role | result.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Replica = require(ReplicatedStorage.Packages.Replica).Client
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)

local RoundController = {}
local player = Players.LocalPlayer

function RoundController.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "RoundBanner", false
	local label = Instance.new("TextLabel")
	label.Size, label.Position = UDim2.fromOffset(420, 28), UDim2.new(0.5, -210, 0, 4)
	label.BackgroundTransparency, label.TextColor3, label.TextScaled = 0.5, Color3.new(1, 1, 1), true
	label.Parent, gui.Parent = gui, player:WaitForChild("PlayerGui")

	local phase, result = "Lobby", ""
	local function refresh()
		label.Text = `{phase} | {player:GetAttribute("Role") or "-"} {result}`
	end
	Replica.OnNew("GameServiceData", function(r)
		phase = r.Data.state
		refresh()
		r:OnSet({ "state" }, function(new) phase = new; result = ""; refresh() end)
	end)
	player:GetAttributeChangedSignal("Role"):Connect(refresh)
	NetWorkEvents.Round.Result.OnClientEvent:Connect(function(winner: string)
		result = `-> {winner}`
		refresh()
	end)
end

return RoundController
