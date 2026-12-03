local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Configuration = require(ReplicatedStorage.Modules.Client.CharacterController.Configuration)
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local Instancer = require(ReplicatedStorage.Packages.Instancer)
const CONFIG = {
    --//DEBUGGING
    debug = true,
    --//Obstacle Check
    ObsCheckSize = Vector3.new(4,1.5,0.1),
    ObsCheckPos = Vector3.new(0,-0.15,0.25),
    ObsCheckDis = 2,
    --//Obstacle narrow Check
    NObsCheckSize = Vector3.new(1.3,1.5,0.1),
    NObsCheckPos = Vector3.new(0,-0.25,0.25),
    NObsCheckDis = 2,
    --//FreeSpace Check
    SpaceCheckSize = Vector3.new(2,2,0.1),
    SpaceCheckPos = Vector3.new(0,0,0.25),
    SpaceCheckDis = 2,
}
CONFIG.SpaceCheckPos += Vector3.yAxis * (CONFIG.ObsCheckPos.Y + CONFIG.ObsCheckSize.Y/2 + CONFIG.SpaceCheckSize.Y/2 ) 


local Vault = {}

function Vault.check(hrp: BasePart,dt: number): boolean
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {hrp.Parent}
    params.RespectCanCollide = true
    local cf = hrp.CFrame
    local forward = cf.LookVector
    local obstacle = EasyCast:blockCast(
        cf * CFrame.new(CONFIG.ObsCheckPos),
        CONFIG.ObsCheckSize,
        forward * CONFIG.ObsCheckDis,
        {
            debug = CONFIG.debug,
            params = params,
        }
    )

    if not obstacle then
        return false
    end

    -- Check if the obstacle is in front of the player
    local hitPos = obstacle.Position
    local relativePos = cf:PointToObjectSpace(hitPos)
    print(relativePos)
    if relativePos.Z >= 0 then
        return false
    end

    local nObstacle = EasyCast:blockCast(
        cf * CFrame.new(CONFIG.NObsCheckPos),
        CONFIG.NObsCheckSize,
        forward * CONFIG.NObsCheckDis,
        {
            debug = CONFIG.debug,
            params = params,
            config = {
                ShapeColor = Color3.fromRGB(255,0,255)
            }
        }
    )
    if not nObstacle then
        return false
    end

    -- Top surface check - relative to obstacle check position
    local topObstacle = EasyCast:blockCast(
        cf * CFrame.new(CONFIG.SpaceCheckPos),
        CONFIG.SpaceCheckSize,
        forward * CONFIG.SpaceCheckDis,
        {
            debug = CONFIG.debug,
            params = params,
            config = {
                ShapeColor = Color3.fromRGB(255, 0, 0),
            },
        }
    )

    if topObstacle then
        return false
    end


    return true
end

function Vault.run(hrp: BasePart, humanoid: Humanoid): boolean
    local direction = hrp.CFrame.LookVector + Vector3.yAxis * 0.5
    local speed = humanoid.WalkSpeed
    local Att = Instance.new("Attachment")
    Att.Parent = hrp
    local Velocity :LinearVelocity = Instancer.new "LinearVelocity" {
        Name = "VaultVelocity",
        properties = {
            ForceLimitsEnabled = false,
            RelativeTo = Enum.ActuatorRelativeTo.World,
            VelocityConstraintMode = Enum.VelocityConstraintMode.Line,
            Attachment0 = Att,
            Parent = hrp,
            LineDirection = direction,
            LineVelocity = (math.max(Configuration.CrouchSpeed,speed)) * 1.5
        }
    }
    Debris:AddItem(Att,0.25)
    Debris:AddItem(Velocity,0.25)


    return true
end

return Vault
