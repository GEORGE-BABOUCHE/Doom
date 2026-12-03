local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Configuration = require(ReplicatedStorage.Modules.Client.CharacterController.Configuration)
local StateManager = require(ReplicatedStorage.Modules.Client.CharacterController.StateManager)


--//Speed Table
local StateSpeeds = {
    ["Walking"] = Configuration.WalkSpeed,
    ["Running"] = Configuration.RunSpeed,
    ["Crouching"] = Configuration.CrouchSpeed,
}

local MovementHandler = {}
MovementHandler.currentSpeed = 0
MovementHandler.targetSpeed = 0

export type MovementHandler = typeof(MovementHandler)

function MovementHandler.updateData(self: MovementHandler,hrp: BasePart,humanoid: Humanoid)
    self.hrp = hrp
    self.humanoid = humanoid
    MovementHandler.currentSpeed = 0
    MovementHandler.targetSpeed = 0
end

function MovementHandler.accelerate(self: MovementHandler, dt: number)
    local acceleration = Configuration.RunSpeed / Configuration.AccelerationTime

    self.currentSpeed = math.min(
        self.currentSpeed + acceleration * dt,
        self.targetSpeed
    )
end

function MovementHandler.decelerate(self: MovementHandler, dt: number, stop: boolean?)
    local deceleration = Configuration.RunSpeed / Configuration.DecelerationTime

    self.currentSpeed = math.max(
        self.currentSpeed - deceleration * dt,
        0
    )

    if stop then
        local velocity = self.hrp.AssemblyLinearVelocity
        local horizontalVelocity = Vector3.new(velocity.X, 0, velocity.Z)

        if horizontalVelocity.Magnitude > 0.001 then
            local direction = horizontalVelocity.Unit

            self.hrp.AssemblyLinearVelocity = Vector3.new(
                direction.X * self.currentSpeed,
                velocity.Y,
                direction.Z * self.currentSpeed
            )
        end
    end
end

function MovementHandler.step(self: MovementHandler,dt: number)
    local state = StateManager.state
    if not state.moving then
        self.targetSpeed = 0
        self:decelerate(dt,true)
    else
        self.targetSpeed = StateSpeeds[state.movementState.Name] or 0
        if self.currentSpeed == self.targetSpeed then return end
        if self.currentSpeed < self.targetSpeed then
            self:accelerate(dt)
        else
            self:decelerate(dt)
        end
    end
    self.humanoid.WalkSpeed = self.currentSpeed
end

return MovementHandler
