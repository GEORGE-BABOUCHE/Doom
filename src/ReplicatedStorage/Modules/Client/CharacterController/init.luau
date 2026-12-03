local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RocketStorage = workspace:WaitForChild("Rockets")


local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local InputHandler = require(script.InputHandler)
local MovementHandler = require(script.MovementHandler)
local RocketManager = require(script.RocketManager)
local StateManager = require(script.StateManager)
local trove = require(ReplicatedStorage.Packages.trove)
local CharacterController = {}
CharacterController.__index = CharacterController

function CharacterController.init(player :Player)
    local self = setmetatable({}, CharacterController)
    self.player = player
    self.char = player.Character or player.CharacterAdded:Wait()
    self.hrp = self.char:WaitForChild("HumanoidRootPart")
    self.humanoid = self.char:WaitForChild("Humanoid") ::Humanoid
    self.camera = workspace.CurrentCamera
    self._trove = trove.new

    InputHandler:init()
    MovementHandler:updateData(self.hrp, self.humanoid)--//Movement Handler
    StateManager:updateData(self.char, self.hrp, self.humanoid)
    self._trove():BindToRenderStep("Character Controller step", Enum.RenderPriority.Camera.Value, function(dt: number)
        self:_step(dt)
    end)
    self._trove():Connect(NetWorkEvents.Player.RocketAssigned.OnClientEvent, function()
        self.rocket = RocketManager.new(RocketStorage:FindFirstChild(player.UserId))
    end)
    self._trove():Connect(player.CharacterAdded, function(char)
        self.char = char
        self.hrp = self.char:WaitForChild("HumanoidRootPart")
        self.humanoid = self.char:WaitForChild("Humanoid") ::Humanoid
        MovementHandler:updateData(self.hrp, self.humanoid)--//Movement Handler
        StateManager:updateData(self.char, self.hrp, self.humanoid)
    end)
end



function CharacterController:_step(dt)
    if self.rocket then
        self.rocket:step(dt)
    else
        StateManager:step(dt)
        MovementHandler:step(dt)
    end
end

return CharacterController
