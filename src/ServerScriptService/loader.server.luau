local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServiceLoader = require(ServerScriptService.Modules.ServiceLoader)
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)

ServiceLoader.load(ServerScriptService.Services)

NetWorkEvents.Debug.Ping.OnServerEvent:Connect(function(player: Player, n: number)
	NetWorkEvents.Debug.Pong:FireClient(player, n)
end)
