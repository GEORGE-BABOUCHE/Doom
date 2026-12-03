
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InputHandler = require(script.Parent.InputHandler)
local Instancer = require(ReplicatedStorage.Packages.Instancer)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local RocketManager = {}
RocketManager.__index = RocketManager

local acceleration = 350
local airFriction = 2
local rotationSpeed = 3

function RocketManager.new(rocket: BasePart)
    local self = setmetatable({}, RocketManager)

    self.rocket = rocket
    self.character = player.Character
    self.hrp = self.character:FindFirstChild("HumanoidRootPart")
    self.humanoid = self.character:FindFirstChild("Humanoid")

    self.hrp.Anchored = true

    -- Additional WASD rotation
    self.rotationOffset = CFrame.identity

    self.att = Instancer.new "Attachment" {
        properties = {
            Parent = rocket
        }
    }

    self.AlignOrientation = Instancer.new "AlignOrientation" {
        properties = {
            Attachment0 = self.att,
            RigidityEnabled = false,
            Responsiveness = 250,
            MaxTorque = math.huge,
            Mode = Enum.OrientationAlignmentMode.OneAttachment,
            AlignType = Enum.AlignType.AllAxes,
            Parent = rocket
        }
    }

    camera.CameraSubject = rocket

    return self
end

function RocketManager:step(dt: number)
    local rocket = self.rocket
    local cameraCF = camera.CFrame

    -- Character positioning
    self.hrp.Position = rocket.Position

    -- Thrust
    local velocity = rocket.AssemblyLinearVelocity

    if InputHandler.intent.click then
        velocity += rocket.CFrame.UpVector * acceleration * dt
    end

    velocity *= math.exp(-airFriction * dt)

    rocket.AssemblyLinearVelocity = velocity

    -- Camera-relative WASD input
    local moveDirection = self.humanoid.MoveDirection

    local cameraForward = Vector3.new(
        cameraCF.LookVector.X,
        0,
        cameraCF.LookVector.Z
    )

    local cameraRight = Vector3.new(
        cameraCF.RightVector.X,
        0,
        cameraCF.RightVector.Z
    )

    local forwardInput = moveDirection:Dot(cameraForward.Unit)
    local rightInput = moveDirection:Dot(cameraRight.Unit)

    -- Accumulate local rotational offset
    local rotationDelta =
        CFrame.fromAxisAngle(
            Vector3.xAxis,
            -forwardInput * rotationSpeed * dt
        )
        *
        CFrame.fromAxisAngle(
            Vector3.zAxis,
            -rightInput * rotationSpeed * dt
        )

    self.rotationOffset = self.rotationOffset * rotationDelta

    -- Camera base rotation, adjusted for rocket's Y-axis nose
    local baseRotation =
        cameraCF.Rotation * CFrame.Angles(-math.pi / 2, 0, 0)

    -- Combine both rotations
    self.AlignOrientation.CFrame =
        baseRotation * self.rotationOffset
end

function RocketManager:destroy()
    self.hrp.Anchored = false

    self.att:Destroy()
    self.AlignOrientation:Destroy()
end

return RocketManager
