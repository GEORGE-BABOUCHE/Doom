local QuickNet = require("./QuickNet")

local data = QuickNet.Data

local Events = {
    Player = {},
    GamePlay = {},
}


Events.Player.RocketAssigned = QuickNet:register("RocketAssigned")


return Events
