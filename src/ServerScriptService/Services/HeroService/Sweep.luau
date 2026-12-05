--!strict
-- A projectile that does NOT stop on hits: it travels the whole way (max distance) and `fn(point)` runs at points along the path as
-- it passes them (carve voxels, hit enemies). Timed by distance / speed; `alive()` lets the caller cancel (new equip, death).
local Sweep = {}

function Sweep.run(from: Vector3, to: Vector3, speed: number, step: number, alive: () -> boolean, fn: (Vector3) -> ())
	local dist = (to - from).Magnitude
	local n = math.max(1, math.floor(dist / step))
	for i = 1, n do
		local f = i / n
		task.delay(dist * f / speed, function() if alive() then fn(from + (to - from) * f) end end)
	end
end

return Sweep
