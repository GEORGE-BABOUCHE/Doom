--!strict
-- Pure dt accumulator: how many bots to spawn this step. Frame-rate independent.
local SpawnScheduler = {}
export type State = { acc: number }

function SpawnScheduler.new(): State
	return { acc = 0 }
end

-- interval: seconds per spawn (already scaled by level). Never exceeds the room left under the cap.
function SpawnScheduler.step(s: State, dt: number, interval: number, alive: number, cap: number): number
	if alive >= cap then s.acc = 0; return 0 end -- no banking while capped, so no burst after kills
	s.acc += dt
	local n = math.min(math.floor(s.acc / interval), cap - alive)
	s.acc -= n * interval
	return n
end

return SpawnScheduler
