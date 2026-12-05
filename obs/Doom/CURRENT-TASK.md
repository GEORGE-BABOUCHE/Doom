# Current Task (2026-12-04, end of session)
**Read first:** this file, then only the note you need ([[HOW-IT-WORKS]], [[00-Index]]). Complete GDD is the source of truth; overrides in [[Decisions]]. Hero details and per-round changes: [[Heroes]] (Notes/Heroes.md, rounds 3-11).

## State
All 5 heroes built and tested solo. THE GAME IS R6 (see "Round 11"): `Shared/Rig.standHeight`, R6 bot templates (PrimaryPart = HumanoidRootPart), `StarterPlayer/StarterCharacter` R6 model (place-file instance). Movement abilities run through `Client/Mover` (scripted); Spider's wall crawl is `Client/Cling` (jump near a wall, camera-relative W on the surface, all-fours R6 pose, auto corner/ceiling switching); Iron's Hulkbuster is a worn 12-stud placeholder suit (`IronBuster` SCALE 0.6) thrown + exploded at the end; Doombot Heal repairs Doom's Shield (verified). Phase 3 and voxels done.

## WAITING for the user
- Save the place (Ctrl+S): it holds the new R6 `StarterCharacter` and `EnableMouseLockOption = false`. Check Game Settings > Avatar > R6.
- Feel/balance feedback: crawl (speed 11, `SPEED`/`LOCK` in Cling.luau), Thor recall (0.3 s) + auto-recall 0.5 s (`Throw.AutoRecall`), Thor flight, Hulk leap/boulder, Hulkbuster kit, Spider grapple, flight AO responsiveness (200).
- Design call: where the `DoombotSpawn` hatches go (tag parts "DoombotSpawn"; none on the map, fallback spawn is used).
- A 2-player test (nothing seen by a second client yet).

## Known gaps / unverified
- Doombot hover height on R6 with a real Doombot unit (uses `Rig.standHeight`; my solo check was inconclusive).
- Crawl pose is local to the owner's client; limbs may clip the wall (R6 limbs collide), not checked with a real camera/mouse.
- Hero flight, hover and crawl are client-enforced (shortcut notes); no server speed validation.
- Touch layout (ATK button, hidden Ab4 for Iron, jump-to-crawl on touch) never seen on a device.

## Test gotchas (save time)
- `execute_luau` (Server) `require` of a service = a SEPARATE module instance: register test units from a real `Script` in ServerScriptService. Calls issued in the same message may run in parallel: sequence setup before firing events.
- `execute_luau` resets a Scriptable camera at the end of the call; keep a RenderStepped loop that re-sets it (see Notes/Heroes.md round 8).
- Play must be restarted after any client or server module edit; `touch` files for Argon; syntax check with `luau-analyze.exe` (only SyntaxError lines matter, Roblox globals are reported as unknown).
- Ult needs `UltCharge = 100` set from the Server datamodel, then press V.
