local Configuration = require(script.Parent.Configuration)
-- DEFAULTS
const DEFAULT_FOV = Configuration.DefaultFOV

-- CameraModule.luau
--

local CameraModule = {}
CameraModule.Camera = workspace.CurrentCamera

function CameraModule.lerpFOV(BaseFOV :number?,targetFOV :number?, alpha :number)
    CameraModule.Camera.FieldOfView = math.lerp(BaseFOV or DEFAULT_FOV, targetFOV or DEFAULT_FOV, alpha)
    return CameraModule.Camera.FieldOfView
end

function CameraModule.setSubject(Instance :Instance)
    CameraModule.Camera.CameraSubject = Instance
end

function CameraModule.resetFOV()
    CameraModule.Camera.FieldOfView = DEFAULT_FOV
end

return CameraModule
