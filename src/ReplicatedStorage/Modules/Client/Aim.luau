--!strict
-- Where the crosshair points, shared by every controller. With a mouse it is the cursor; on touch/gamepad (no mouse)
-- the crosshair is the centre of the screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)

local Aim = {}

-- The crosshair point. The camera ray only STARTS at the character's depth (its projection onto the ray): whatever sits between the camera
-- and the character (a wall behind, a pillar at the camera) can no longer swallow the aim. Returns the point and the camera ray direction.
function Aim.point(ch: Model): (Vector3?, Vector3?)
	local cam = workspace.CurrentCamera
	if not cam then return nil, nil end
	local m = if UserInputService.MouseEnabled then UserInputService:GetMouseLocation() else cam.ViewportSize / 2
	local ray = cam:ViewportPointToRay(m.X, m.Y)
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local origin = ray.Origin
	if root then
		local along = (root.Position - origin):Dot(ray.Direction)
		if along > 0 then origin += ray.Direction * along end
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ch }
	local hit = EasyCast:rayCast(origin, ray.Direction * 500, { params = params })
	return (if hit then hit.Position else origin + ray.Direction * 500), ray.Direction
end

-- Unit direction from the weapon origin to the crosshair point. `up` = how far above the root the server fires from (beams start
-- at chest height); without it the shot is parallel-shifted and misses small targets.
function Aim.dir(ch: Model, root: BasePart, up: number?): Vector3?
	local p, camDir = Aim.point(ch)
	local d = p and p - (root.Position + Vector3.new(0, up or 0, 0))
	if not d or d.Magnitude < 1e-3 then return camDir end
	-- a point right at / behind the weapon would flip or jitter the aim: fall back to the camera's own direction
	if camDir and (d.Magnitude < 3 or d.Unit:Dot(camDir) < 0.2) then return camDir end
	return d.Unit
end

return Aim
