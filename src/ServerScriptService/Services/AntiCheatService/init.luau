--!strict
-- Pure validators for client claims (rate limiting is QuickNet's own per-event RateLimit), plus the movement guard (GDD 26
-- speed/fly/teleport): every Sample seconds each living player's horizontal travel is compared with the fastest speed the server
-- allows them. Bursts the server started (hero moves MoveSeq, Doombot DashSeq) raise that speed to the move's own speed for its
-- length; nothing a client can trigger switches the check off. Each window is judged one sample late (latency / client prediction).
-- A breach rubber-bands to the last good position and raises a decaying suspicion score; reaching FlagScore logs a warning.
-- Launches: a server knockback of a living player must go through HeroService setMove ("vel"/"ballistic") so the cap follows it,
-- or the server must own the body meanwhile (dead/ragdolled bodies are server-owned and skipped).
-- shortcut: horizontal only (no vertical fly/altitude check: Spider crawl and hero leaps make altitude ambiguous) and no kick; add both
-- once it has been tuned against real network play.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)
local MoveRules = require(script.MoveRules)

local AntiCheat = {}
local G = Config.MoveGuard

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


-- Per player: `good` = last position judged fine; `prev` = position at the last sample, judged one sample LATE so an ability request
-- that reaches us after the movement it explains (client prediction, latency) still counts. `grace` (full exemption) is only for
-- what the server does itself: a new character, `teleported`. Authorised moves never exempt: they raise `boost` to their own speed.
type Track = {
	ch: Model, good: Vector3, prev: Vector3, prevDt: number, acc: number, grace: number, seqs: string,
	score: number, flagged: boolean, peak: number, peakUntil: number, boost: number, budget: number, boostUntil: number,
	dir: Vector3?, anchor: Vector3?, -- dir: the current budget's known horizontal direction (nil = any); anchor: last web-swing anchor seen
}
local tracks: { [Player]: Track } = {}

-- A server teleport of an existing character (admin tp) must not be pulled back.
function AntiCheat.teleported(ch: Model)
	for _, t in tracks do if t.ch == ch then t.grace = os.clock() + G.Grace end end
end

-- Fastest horizontal speed the server currently allows this character from its own state (not counting move bursts).
local function maxSpeed(ch: Model, hum: Humanoid): number
	local s = hum.WalkSpeed -- the server sets it (sprint, Overdrive, injuries, slows, crawl)
	if ch:GetAttribute("Mode") == "Flight" then s = math.max(s, Config.Doom.Flight.Speed) end
	if ch:GetAttribute("Flying") then s = math.max(s, Config.Heroes.Iron.Flight.Speed) end
	if ch:GetAttribute("Team") == "Bot" then s = math.max(s, Config.Doombot.Hover.Speed) end
	if ((ch:GetAttribute("SlideUntil") :: number?) or 0) > workspace:GetServerTimeNow() then s = math.max(s, Config.Soldier.Slide.Speed) end
	return s
end

-- Pure: horizontal speed of the scripted move the server just authorised (HeroService setMove attributes).
function AntiCheat.moveSpeed(kind: string?, speed: number?, vel: Vector3?): number
	if kind == "dash" or kind == "fly" then return speed or 0 end
	local v = vel or Vector3.zero
	return Vector3.new(v.X, 0, v.Z).Magnitude -- vel / ballistic (also how a future server knockback should be sent)
end

-- An authorised move adds at most its own length (speed x secs) to a window; it stays known for a sample past Grace (judged late).
-- `dir` = the move's horizontal direction when the server knows it (bursts, leaps, the web swing), nil when the client steers it
-- (dash, fly): a directed budget only pays for travel along it. Mixing with an unspent undirected budget stays undirected.
local function boost(t: Track, speed: number, secs: number, now: number, dir: Vector3?)
	if now >= t.boostUntil or t.budget <= 0 then t.boost, t.budget, t.dir = 0, 0, dir
	elseif t.dir == nil or dir == nil then t.dir = nil
	else t.dir = dir end
	t.boost, t.budget = math.max(t.boost, speed), math.max(t.budget, MoveRules.boostBudget(G, speed, secs))
	-- long expiry: client physics reaches us well after its ability request (latency + interpolation; ~2 s seen at 390 ms ping).
	-- Safe because the budget is spent once: waiting only lets the move's own length be used, never more.
	t.boostUntil = math.max(t.boostUntil, now + secs + G.BoostKeep)
end

function AntiCheat.Tick(_, dt: number)
	local now = os.clock()
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not (ch and root and hum) then continue end
		local pos = root.Position
		local old = tracks[p]
		local t: Track
		if old and old.ch == ch then t = old else -- new character (spawn, conversion): fresh baseline, keep the score
			t = { ch = ch, good = pos, prev = pos, prevDt = 0, acc = 0, grace = now + G.Grace, seqs = "", score = if old then old.score else 0,
				flagged = if old then old.flagged else false, peak = 0, peakUntil = 0, boost = 0, budget = 0, boostUntil = 0, dir = nil, anchor = nil }
			tracks[p] = t
		end
		-- Dead or ragdolled (the server owns the body): the client cannot move it, so follow it; checking resumes from here when the
		-- client gets it back. Keyed on network ownership, which a client cannot fake (no "ragdolled" flag to abuse).
		local serverOwned = root.Anchored or root:GetNetworkOwner() == nil
		if serverOwned or hum.Health <= 0 or now < t.grace then
			t.good, t.prev, t.prevDt, t.acc = pos, pos, 0, 0
			continue
		end
		t.score = math.max(0, t.score - G.ScoreDecay * dt)
		-- authorised bursts raise the cap to their own speed (never switch the check off)
		local seqs = `{ch:GetAttribute("MoveSeq")}/{ch:GetAttribute("DashSeq")}`
		if seqs ~= t.seqs then
			local hero, bot = string.match(seqs, "^(.-)/(.*)$")
			local oldHero, oldBot = string.match(t.seqs, "^(.-)/(.*)$")
			if t.seqs ~= "" and hero ~= oldHero then
				local kind, vel = ch:GetAttribute("MoveKind") :: string?, (ch:GetAttribute("MoveVel") :: Vector3?) or Vector3.zero
				local secs = (ch:GetAttribute("MoveSecs") :: number?) or 0.3
				if kind == "ballistic" then -- MoveSecs is only its cap: budget the real airtime
					secs = math.min(secs, MoveRules.airtime((ch:GetAttribute("MoveHold") :: number?) or 0.1, vel.Y, workspace.Gravity))
				end
				local flat = Vector3.new(vel.X, 0, vel.Z)
				local dir = if (kind == "vel" or kind == "ballistic") and flat.Magnitude > 1 then flat.Unit else nil
				boost(t, AntiCheat.moveSpeed(kind, ch:GetAttribute("MoveSpeed") :: number?, vel), secs, now, dir)
			end
			if t.seqs ~= "" and bot ~= oldBot then boost(t, Config.Doombot.Dash.Speed, Config.Doombot.Dash.Seconds, now) end
			t.seqs = seqs
		end
		-- web swing: a directed budget toward the anchor, as long as the line (it used to allow swing speed in any direction)
		local anchor = ch:GetAttribute("SwingAnchor")
		if typeof(anchor) == "Vector3" then
			if anchor ~= t.anchor then
				t.anchor = anchor
				local to = Vector3.new(anchor.X - pos.X, 0, anchor.Z - pos.Z)
				local W = Config.Heroes.Spider.Swing
				if to.Magnitude > 1 then boost(t, W.Speed, to.Magnitude / W.Speed, now, to.Unit) end
			end
		else
			t.anchor = nil
		end
		-- keep the highest allowed speed for Grace + a round trip: the client only slows once our lower speed reaches it, and we see
		-- its movement a trip later still (Overdrive/flight end)
		local ping = MoveRules.ping(G, p:GetNetworkPing())
		local s = maxSpeed(ch, hum)
		if s >= t.peak then t.peak, t.peakUntil = s, now + G.Grace + 2 * ping elseif now > t.peakUntil then t.peak = s end
		t.acc += dt
		if t.acc < G.Sample then continue end
		-- judge the PREVIOUS window (good -> prev) with everything we know now
		local base = MoveRules.allowedTravel(G, t.peak, t.prevDt, ping)
		local dx, dz = t.prev.X - t.good.X, t.prev.Z - t.good.Z
		local d = math.sqrt(dx * dx + dz * dz)
		local u = t.dir
		local ok, left = MoveRules.judge(dx, dz, base, if now < t.boostUntil then t.budget else 0, t.boost * (t.prevDt + ping) * G.Slack, u and u.X, u and u.Z)
		t.budget = left -- a move's length is spent once, whichever windows it lands in
		if workspace:GetAttribute("DebugMoveGuard") then -- tuning aid: last few verdicts on the player
			local log = `{math.floor(d)}/{math.floor(base)}+{math.floor(left)} peak{math.floor(t.peak)} boost{math.floor(t.boost)} {if ok then "ok" else "BREACH"}`
			p:SetAttribute("MoveDbg", (string.sub(((p:GetAttribute("MoveDbg") :: string?) or "") .. " | " .. log, -600)))
		end
		if ok then
			t.good, t.prev, t.prevDt = t.prev, pos, t.acc
		else
			t.score += 1
			p:SetAttribute("MoveBreaches", ((p:GetAttribute("MoveBreaches") :: number?) or 0) + 1) -- visible for tuning / admin
			if t.score >= G.FlagScore and not t.flagged then
				t.flagged = true
				warn(`[AntiCheat] {p.Name} ({p.UserId}) movement suspicion {math.floor(t.score)}: {math.floor(d)} studs in {string.format("%.2f", t.prevDt)} s`)
			end
			ch:PivotTo(CFrame.new(t.good) * root.CFrame.Rotation) -- rubber-band (silent) to the last judged-good spot
			root.AssemblyLinearVelocity = Vector3.zero
			t.prev, t.prevDt = t.good, 0
		end
		t.acc = 0
	end
end

function AntiCheat.Start()
	Players.PlayerRemoving:Connect(function(p) tracks[p] = nil end)
end

return AntiCheat
