--!strict
-- Dev only: G = blast where the mouse points (the server ignores it outside Studio). Debris is made by VoxManager on the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)

local VoxelRenderer = {}

function VoxelRenderer.Start()
	if not RunService:IsStudio() then return end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.G then return end
		local cam, char = workspace.CurrentCamera, Players.LocalPlayer.Character
		if not (cam and char) then return end
		local m = UserInputService:GetMouseLocation()
		local ray = cam:ViewportPointToRay(m.X, m.Y)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
		if hit then NetWorkEvents.Debug.Blast:FireServer(hit.Position) end
	end)
end

return VoxelRenderer
