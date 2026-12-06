--!strict
-- Pure movement-guard maths (spec: tests/AntiCheat/MoveRules.spec.luau). g = Config.MoveGuard ({ Slack, Extra }).
local MoveRules = {}

-- Most horizontal studs a player may cover in `dt` s at `speed` studs/s with `ping` s of latency.
function MoveRules.allowedTravel(g: { Slack: number, Extra: number }, speed: number, dt: number, ping: number): number
	return speed * (dt * g.Slack + ping) + g.Extra
end

-- Ping the guard trusts: capped, so a lag switch (deliberately delayed traffic) cannot buy extra room.
function MoveRules.ping(g: { MaxPing: number }, raw: number): number
	return math.clamp(raw, 0, g.MaxPing)
end

-- How long a ballistic launch really travels: held launch velocity, then up and back down under gravity (MoveSecs is only a cap).
function MoveRules.airtime(hold: number, upSpeed: number, gravity: number): number
	return hold + 2 * math.max(upSpeed, 0) / gravity + 0.5 -- + margin: landing lower than the take-off (off a ledge) falls longer
end

-- Total extra studs an authorised move (speed for secs) grants: its own length, ONCE (windows spend it, see judge).
function MoveRules.boostBudget(g: { Slack: number }, speed: number, secs: number): number
	return speed * (secs + 0.05) * g.Slack
end

-- One window: travelled (dx, dz), `base` = allowedTravel for it, `budget` = boost studs left, `cap` = the most the boost can add in
-- this window (boost speed * (dt + ping) * Slack). (ux, uz) = the move's known horizontal direction (unit) or nil when the client
-- picks it (dash, fly): a directed move's budget only pays for travel ALONG that direction; sideways travel must fit `base`.
-- Returns ok and the budget left after this window.
function MoveRules.judge(dx: number, dz: number, base: number, budget: number, cap: number, ux: number?, uz: number?): (boolean, number)
	local room = math.min(budget, cap)
	if ux and uz then
		local use = math.clamp(dx * ux + dz * uz, 0, room) -- the part of the travel the move explains
		local rx, rz = dx - use * ux, dz - use * uz
		local ok = math.sqrt(rx * rx + rz * rz) <= base
		return ok, if ok then budget - use else budget
	end
	local d = math.sqrt(dx * dx + dz * dz)
	local ok = d <= base + room
	return ok, if ok then budget - math.max(0, d - base) else budget
end

return MoveRules
