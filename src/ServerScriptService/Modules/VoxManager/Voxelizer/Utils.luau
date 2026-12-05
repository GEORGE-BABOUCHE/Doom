local Utils = {}

-- Squared distance from a point to an axis-aligned box.
function Utils.distanceSqFromPointToAABB(point: Vector3, center: Vector3, half: Vector3): number
	local dx = math.max(math.abs(point.X - center.X) - half.X, 0)
	local dy = math.max(math.abs(point.Y - center.Y) - half.Y, 0)
	local dz = math.max(math.abs(point.Z - center.Z) - half.Z, 0)
	return dx * dx + dy * dy + dz * dz
end

-- True when the whole box is inside the sphere (its farthest corner is).
function Utils.isAABBInsideSphere(center: Vector3, half: Vector3, sphereCenter: Vector3, radius: number): boolean
	local far = Vector3.new(math.abs(center.X - sphereCenter.X) + half.X, math.abs(center.Y - sphereCenter.Y) + half.Y, math.abs(center.Z - sphereCenter.Z) + half.Z)
	return far.Magnitude <= radius
end

function Utils.isAABBOutsideSphere(center: Vector3, half: Vector3, sphereCenter: Vector3, radius: number): boolean
	return Utils.distanceSqFromPointToAABB(sphereCenter, center, half) >= radius * radius
end

return Utils
