--!strict
-- Pure validators for client claims. Rate limiting is QuickNet's own per-event RateLimit.
local AntiCheat = {}

local function finite(n: number): boolean
	return n == n and math.abs(n) < math.huge
end

function AntiCheat.validVector(v: Vector3): boolean
	return finite(v.X) and finite(v.Y) and finite(v.Z)
end

function AntiCheat.validDirection(v: Vector3): boolean
	return AntiCheat.validVector(v) and math.abs(v.Magnitude - 1) < 0.01
end

function AntiCheat.withinRange(a: Vector3, b: Vector3, maxStuds: number): boolean
	return AntiCheat.validVector(a) and AntiCheat.validVector(b) and (a - b).Magnitude <= maxStuds
end

return AntiCheat
