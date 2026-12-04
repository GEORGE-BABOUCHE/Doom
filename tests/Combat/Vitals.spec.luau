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
