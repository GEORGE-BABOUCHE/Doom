local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RocketHandler = require(ServerScriptService.Modules.RocketHandler)
local EasyTimer = require(ReplicatedStorage.Packages.EasyTimer)
local trove = require(ReplicatedStorage.Packages.trove)

const CONFIG = {
    Time = 560,
}

local Survival = {}



function Survival.Play(self)
    local trove = trove.new()
    local players = table.clone(self.players)
    local hunterIndx = math.random(1,#players)
    local hunter = players[hunterIndx]
    RocketHandler.Assign(hunter)
    table.remove(players,hunterIndx)
    print(hunter)
    
    local Ended = false
    local timer = EasyTimer.new("Survival",CONFIG.Time)
    self:updateTimer(CONFIG.Time)
    trove:Connect(self.signals.Left, function(player: Player)
        if player == hunter then
            Ended = true
        else
           local i = table.find(players, player)
           table.remove(players,i)
        end
    end)
    trove:Connect(self.signals.Eliminated, function(player: Player)
           local i = table.find(players, player)
           table.remove(players,i)
    end)
    trove:Connect(timer.ended, function()
        Ended = true
    end)
    
    repeat
    task.wait(0.5)
   -- if #players == 0 then Ended = true end
    until Ended
    
    trove:Destroy()
    warn("Game Ended")
end


return Survival
