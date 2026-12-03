local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EasyDebug = require(ReplicatedStorage.Modules.Shared.EasyDebug)
local Configuration = require(script.Parent.Configuration)
local Enums = require(script.Parent.Enums)
local InputHandler = require(script.Parent.InputHandler)
local Vault = require(script.Vault)

local MovementStates = Enums.movementStates

local StateManager = {}
StateManager.__index = StateManager
StateManager.state = {
    Surface = Enum.Material.Air,
    moving = false,
    movementState = MovementStates.Idling,
    Stamina = 100,
    direction = Vector3.zero
}
StateManager.lastchange = 0
StateManager.lastState = MovementStates.Idling
StateManager.lastdrain = 0

StateManager._stateStep = function(self : stateManager,...) end
export type stateManager = typeof(StateManager)

local StateConfig = {
    {
        state = MovementStates.Running,
        requiresMovement = true,
        requiresStamina = true,
        requiresIntent = "Run",
    },
    {
        state = MovementStates.Crouching,
        requiresIntent = "Crouch",
    },
    {
        state = MovementStates.Walking,
        requiresMovement = true,
    },
    {
        state = MovementStates.Idling,
    },
}

local jumpActions = {
    {
        name = "Vault",
        run = function(self)
            local result,data = Vault.check(self.hrp)
            if result then
                Vault.run(self.hrp, self.humanoid,data)
                return true
            end
            return false
        end,
    },
}

function StateManager.determineMovementState(self: stateManager,dt: number)
    local intent = InputHandler.intent
    local isMoving = self.humanoid.MoveDirection.Magnitude > 0
    self.state.moving = isMoving
    for _, config in ipairs(StateConfig) do
        if config.requiresMovement and not isMoving then continue end
        if config.requiresIntent and not intent[config.requiresIntent] then continue end
        if config.requiresStamina and self.state.Stamina <= 0 then continue end

        if config.state == self.state.movementState then
            self.lastchange += dt
             return
        end
        self.lastState = self.state.movementState
        self.state.movementState = config.state
        if config.onStart then config.onStart(self) end
        self._stateStep = config.onStep
        self.lastchange = 0
        return
    end
end

function StateManager.updateData(self: stateManager,char: Model,hrp: BasePart, humanoid: Humanoid)
    self.char = char
    self.hrp = hrp
    self.humanoid = humanoid

    self.humanoid.UseJumpPower = true
    self.humanoid.JumpPower = Configuration.JumpPower
    self.humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)

    self.humanoid.StateChanged:Connect(function(_, newState)
        if newState == Enum.HumanoidStateType.Freefall
            or newState == Enum.HumanoidStateType.Landed then

            self.humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
        end
    end)

end

function StateManager.setSurface(self: stateManager)
    self.state.Surface = self.humanoid.FloorMaterial
end

function StateManager.stamina(self: stateManager,dt)
    if self.state.movementState == Enums.movementStates.Running and self.state.Stamina > 0 then
        self.state.Stamina -= Configuration.StaminaDrain * dt
        self.lastdrain = time()
    elseif time() - self.lastdrain >= Configuration.StaminaRegenCooldown and self.state.Stamina < 100 then
        self.state.Stamina += Configuration.StaminaRegen * dt
    end
end

function StateManager.onJump(self: stateManager)
    InputHandler.intent.Jump = false

    for _, action in ipairs(jumpActions) do
        local timer, handled = EasyDebug.time(action.run,action.name, self,dt)
        timer:Annouce(action.name .. " took :", "to be checked"):Save():Average(true)


        if handled then
            return
        end
    end

    local humanoid = self.humanoid

    -- Do not turn repeated requests in the air into extra jumps.
    if humanoid.FloorMaterial == Enum.Material.Air then
        return
    end

    local state = humanoid:GetState()

    if state ~= Enum.HumanoidStateType.Running
        and state ~= Enum.HumanoidStateType.Landed then
        return
    end

    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
end

function StateManager.step(self: stateManager,dt: number)
    self.state.direction = self.humanoid.MoveDirection
    self:determineMovementState(dt)
    self:stamina(dt)
    if self._stateStep then self:_stateStep(dt) end
    if InputHandler.intent.Jump and self.humanoid:GetState() ~= Enum.HumanoidStateType.Jumping then self:onJump() end
    self:setSurface()
end

function StateManager.getState(self: stateManager)
    return self.state
end

return StateManager
