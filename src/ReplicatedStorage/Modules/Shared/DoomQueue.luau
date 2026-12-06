--!strict
-- Doom selection (GDD 13 + 20), pure: a weighted draw. Weight = (priority + 1) x new-player boost. Priority (saved) grows by 1 each
-- round a player is not Doom and resets to 0 when they are. New players weigh 2x for their first 3 rounds, tapering to 1x over
-- rounds 4-6. Spec: tests/Round/DoomQueue.spec.luau
local DoomQueue = {}

-- `rounds` = rounds already played (saved Stats.Rounds).
function DoomQueue.newPlayerMult(rounds: number): number
	if rounds < 3 then return 2 end
	return math.max(1, 2 - (rounds - 2) * 0.25) -- 4th round 1.75, 5th 1.5, 6th 1.25, then 1
end

function DoomQueue.weight(priority: number, rounds: number): number
	return (math.max(0, priority) + 1) * DoomQueue.newPlayerMult(rounds)
end

-- Weighted pick: `r01` in [0, 1). Returns the chosen key (nil for an empty list).
function DoomQueue.pick<K>(entries: { { key: K, weight: number } }, r01: number): K?
	local total = 0
	for _, e in entries do total += e.weight end
	local x = r01 * total
	for _, e in entries do
		x -= e.weight
		if x < 0 then return e.key end
	end
	return if #entries > 0 then entries[#entries].key else nil
end

-- Each key's chance in percent (for the lobby display).
function DoomQueue.chances<K>(entries: { { key: K, weight: number } }): { [K]: number }
	local total = 0
	for _, e in entries do total += e.weight end
	local out = {}
	for _, e in entries do out[e.key] = if total > 0 then e.weight / total * 100 else 0 end
	return out
end

return DoomQueue
