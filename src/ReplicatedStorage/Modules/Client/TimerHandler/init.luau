local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Trove = require(ReplicatedStorage.Packages.trove)
local Replica = require(ReplicatedStorage.Packages.Replica).Client

local player = Players.LocalPlayer
local GamePlay = player.PlayerGui:WaitForChild("GamePlayGui")
local Timer = GamePlay:WaitForChild("Timer") -- children can arrive after the gui itself

local M10UI, M1UI, S10UI, S1UI = Timer:WaitForChild("M10"), Timer:WaitForChild("M1"), Timer:WaitForChild("S10"), Timer:WaitForChild("S1")
local initialY = M10UI.Position.Y.Scale

local tweenInfo = TweenInfo.new(0.2,Enum.EasingStyle.Sine)


local thread
local targets = {}

local function setUI(ui: Frame, n: number)
    local Y = initialY - n

    if targets[ui] == Y then return end
    targets[ui] = Y

    TweenService:Create(ui, tweenInfo, {
        Position = UDim2.fromScale(ui.Position.X.Scale, Y)
    }):Play()
end

local function setTimer(start: number,duration: number)
    local current = duration - (workspace:GetServerTimeNow() - start)
    local remaining = math.max(0, math.ceil(current))

    local Minutes = remaining // 60
    local seconds = remaining % 60

    local M10 = (Minutes // 10) % 10
    local M1 = Minutes % 10

    local S10 = seconds // 10
    local S1 = seconds % 10
    
    setUI(S1UI, S1)
    setUI(S10UI, S10)
    setUI(M1UI, M1)
    setUI(M10UI, M10)
end


local function replicaChanged(replica, new)
    if thread then
        task.cancel(thread)
        thread = nil
    end

    if replica.Data.state == "Lobby" then
        Timer.Visible = false
        setTimer(0, 0)
        return
    end

    Timer.Visible = true

    thread = task.spawn(function()
        while true do
            setTimer(new, replica.Data.timerDuration)
            task.wait(0.5)
        end
    end)
end

Replica.OnNew("GameServiceData", function(replica)
    replicaChanged(replica, replica.Data.startTime)
    replica:OnSet({"startTime"}, function(new)
        replicaChanged(replica, new)
    end)
end)

return true