-- run: luau tests/Hero/HeroRules.spec.luau
local R = require("../../src/ReplicatedStorage/Modules/Shared/HeroRules")
-- cap table (GDD 14)
assert(R.cap(1) == 1 and R.cap(4) == 1 and R.cap(5) == 1 and R.cap(6) == 2 and R.cap(8) == 2 and R.cap(9) == 3 and R.cap(11) == 3 and R.cap(12) == 4 and R.cap(14) == 4 and R.cap(15) == 5 and R.cap(16) == 5)
-- slot caps + total cap, duplicates allowed up to the slot cap, re-picking replaces your own pick
local slots = { Captain = 2, Hulk = 1, Spider = 1 }
local picks = { a = "Hulk" }
assert(not R.canPick(picks, "b", "Hulk", slots, 5), "Hulk has 1 slot")
assert(R.canPick(picks, "b", "Captain", slots, 5) and R.canPick({ a = "Captain" }, "b", "Captain", slots, 5), "Captain has 2 slots")
assert(not R.canPick({ a = "Captain", b = "Captain" }, "c", "Captain", slots, 5), "third Captain refused")
assert(not R.canPick({ a = "Hulk" }, "b", "Spider", slots, 1), "total cap reached")
assert(R.canPick({ a = "Hulk" }, "a", "Spider", slots, 1), "you can swap your own pick at the cap")
assert(not R.canPick({}, "a", "Nobody", slots, 5), "unknown hero")
-- non-stacking: strongest wins, never the sum
assert(R.strongest({ 0.8, 0.8 }) == 0.8 and R.strongest({ 0.8, 0.6, 1 }) == 0.6 and R.strongest({}) == 1)
-- stagger guardrail: lands once, no re-stun during the stun or the immunity window
local s = { ccUntil = 0, immuneUntil = 0 }
assert(R.tryStagger(s, 10, 1, 2), "first lands")
assert(not R.tryStagger(s, 10.5, 1, 2), "no re-stun while stunned")
assert(not R.tryStagger(s, 12, 1, 2), "no re-stun during immunity")
assert(R.tryStagger(s, 13.1, 1, 2), "lands again after immunity")
-- Doom scaling (GDD 14)
assert(R.doomScale(2).hp == 1 and R.doomScale(3).hp == 1.15 and R.doomScale(4).stunImmunity == 2 and R.doomScale(5).hp == 1.45 and R.doomScale(5).shield == 1.30 and R.doomScale(5).overloadGain == 1.15)
-- launch: a 45 deg throw lands `studs` away (flight time 2*vy/g)
local v = R.launchSpeed(20, 196.2)
assert(math.abs(v * 2 * v / 196.2 - 20) < 1e-6 and R.launchSpeed(-5, 196.2) == 0, "lands 20 studs away")
print("HeroRules OK")
