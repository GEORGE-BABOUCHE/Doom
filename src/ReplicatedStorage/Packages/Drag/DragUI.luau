local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player.PlayerGui

local fusion = require("../Fusion")
local scoped = fusion.scoped

local scope = scoped({
    New = fusion.New,
})

local function DragUI()
    return scope:New("ScreenGui")({
        Name = "DragUI",
        IgnoreGuiInset = true,
        Parent = playerGui,
        DisplayOrder = 99,
    })
end

return DragUI()
