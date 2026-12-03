local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Replica = require(ReplicatedStorage.Packages.Replica).Client
local CharacterController = require(script.Parent.CharacterController)
local TimerHandler = require(script.Parent.TimerHandler)
local player = Players.LocalPlayer

Replica:RequestData()


--//Waits for character 
if not player.Character then player.CharacterAdded:Wait() end
warn("Loader: Character Appearance has loaded")
CharacterController.init(player) --//Character Controller
return true
