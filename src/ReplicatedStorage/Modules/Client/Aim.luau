--!strict
-- Where the crosshair points, shared by every controller. With a mouse it is the cursor; on touch/gamepad (no mouse)
-- the crosshair is the centre of the screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)

local Aim = {}

function Aim.point(ch: Model): Vector3?
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local m = if UserInputService.MouseEnabled then UserInputService:GetMouseLocation() else cam.ViewportSize / 2
	local ray = cam:ViewportPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ch }
	local hit = EasyCast:rayCast(ray.Origin, ray.Direction * 500, { params = params })
	return if hit then hit.Position else ray.Origin + ray.Direction * 500
end

-- Unit direction from the character's root to the crosshair point.
function Aim.dir(ch: Model, root: BasePart): Vector3?
	local p = Aim.point(ch)
	local d = p and p - root.Position
	return if d and d.Magnitude > 1e-3 then d.Unit else nil
end

return Aim
