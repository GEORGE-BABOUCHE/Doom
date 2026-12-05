-- run: luau tests/Combat/Vitals.spec.luau
local V = require("../../src/ServerScriptService/Services/CombatService/Vitals")
local cfg = {
	Bleed = { Light = { Drain = 2, Clot = 8 }, Moderate = { Drain = 4, Clot = 15 }, Severe = { Drain = 8, Clot = 25 } },
	Injury = { Arm = { SpreadMult = 2, ReloadMult = 1.5 }, Leg = { SpeedMult = 0.6, SlideCooldownMult = 1.5 } },
}
-- flat damage (no locational multipliers) and death exactly once
local s = V.new(100)
assert(select(1, V.damage(s, 14)) == 14 and s.hp == 86)
local died = 0
for _ = 1, 10 do local _, _, _, d = V.damage(s, 14); if d then died += 1 end end
assert(died == 1 and s.dead and s.hp == 0, "dies once")
assert(select(1, V.damage(s, 5)) == 0, "no damage after death")
assert(select(1, V.damage(V.new(10), 0 / 0)) == 0, "NaN rejected")
-- shield soaks, breaks once, no spill
local d = V.new(5000); V.setShield(d, 450)
local _, soak, broke = V.damage(d, 400); assert(soak == 400 and not broke and d.hp == 5000)
_, soak, broke = V.damage(d, 100); assert(soak == 50 and broke and d.hp == 5000, "breaks, overflow does not hit hp")
assert(select(1, V.damage(d, 100)) == 100 and d.hp == 4900, "after break hp is hit")
-- bleed: drain x time, auto-clot, dt-safe
local function bleedHp(fps, secs, tier)
	local x = V.new(1000); V.startBleed(x, cfg, tier)
	for _ = 1, math.floor(fps * secs) do V.tick(x, cfg, 1 / fps) end
	return x.hp, x.bleed
end
local h30, b30 = bleedHp(30, 5, "Moderate"); local h144 = bleedHp(144, 5, "Moderate")
assert(math.abs(h30 - h144) < 1e-6 and math.abs(h30 - (1000 - 4 * 5)) < 1e-6 and b30 == "Moderate", "5s moderate = 20 hp at any fps")
local hc, bc = bleedHp(60, 20, "Light"); assert(bc == nil and math.abs(hc - (1000 - 2 * 8)) < 0.1, "light clots after 8s then stops")
-- tier replacement and treatment
local t = V.new(100); V.startBleed(t, cfg, "Light"); V.startBleed(t, cfg, "Severe"); V.startBleed(t, cfg, "Light")
assert(t.bleed == "Severe", "weaker tier does not replace stronger")
V.treat(t, "Light"); assert(t.bleed == "Severe", "bandage does not stop severe")
V.treat(t, "All"); assert(t.bleed == nil)
-- bleed kill fires once
local k = V.new(10); V.startBleed(k, cfg, "Severe"); local n = 0
for _ = 1, 100 do if V.tick(k, cfg, 0.1) then n += 1 end end
assert(n == 1 and k.dead)
-- injuries
local i = V.new(100); assert(V.speedMult(i, cfg) == 1 and V.spreadMult(i, cfg) == 1)
V.injure(i, "Leg"); V.injure(i, "Arm")
assert(V.speedMult(i, cfg) == 0.6 and V.slideCooldownMult(i, cfg) == 1.5 and V.spreadMult(i, cfg) == 2 and V.reloadMult(i, cfg) == 1.5)
print("Vitals OK")
-- downed: 0 hp downs a survivor (once), bleed-out kills once, any hit finishes, revive brings them back
do
	local d = V.new(100)
	local _, _, _, died, downedNow = V.damage(d, 500, true, 25)
	assert(downedNow and not died and d.downed and not d.dead and d.hp == 0, "downed instead of dead")
	V.startBleed(d, cfg, "Severe"); assert(d.bleed == nil, "no bleed while downed")
	for _ = 1, 100 do V.tick(d, cfg, 0.2) end -- 20 s
	assert(d.downed and not d.dead, "still downed before bleed-out")
	local kills = 0
	for _ = 1, 100 do if V.tick(d, cfg, 0.2) then kills += 1 end end
	assert(kills == 1 and d.dead and not d.downed, "bleed-out kills exactly once")
	local r = V.new(100); V.damage(r, 500, true, 25)
	assert(V.revive(r, 30) and r.hp == 30 and not r.downed and not V.revive(r, 30), "revive once")
	local f = V.new(100); V.damage(f, 500, true, 25)
	local _, _, _, fd = V.damage(f, 1, true, 25); assert(fd and f.dead, "a hit on a downed target kills")
	local doom = V.new(100); local _, _, _, dd, dn = V.damage(doom, 500, false); assert(dd and not dn and doom.dead, "non-heroes just die")
end
