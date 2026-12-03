local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Instancer = require(ReplicatedStorage.Packages.Instancer)
local RocketStorage :Folder = Instancer.new "Folder" {
    properties = {
        Name = "Rockets",
        Parent = workspace
    }
}   

local function createRocket(player: Player) 
    local rocket = Instance.new("Part")
    rocket.Size = Vector3.new(2,4,2)
    rocket.Name = player.UserId
    rocket.Position = Vector3.yAxis * 5
    rocket.Parent = RocketStorage
    rocket:SetNetworkOwner(player)
    return rocket
end

local RocketHandler = {}
RocketHandler.rockets = {}

function RocketHandler.Assign(player: Player) 
    if RocketHandler.rockets[player] then return end
    local rocket = createRocket(player)
    NetWorkEvents.Player.RocketAssigned:FireClient(player)
end

return RocketHandler