# Studio testing: tools
- Studio MCP `start_stop_play(is_start, studio_id)`, `get_console_output`. Sync is Argon (not Rojo; `touch` a file if it did not sync). Python is not installed: use node/bash.

# Studio testing (learned the hard way)
- `execute_luau` runs in a separate module context: `require(Service)` there is a DIFFERENT copy than the game's. To touch the real service, create a `Script` with `.Source` under ServerScriptService from `execute_luau` (it runs in the game context). Same for QuickNet: FireServer from execute_luau never reaches the server; use `user_mouse_input` to click through the real client code.
- Client `Hp`/`MaxHp` model attributes replicate hp; `execute_luau` camera changes are reset after each call.
- Argon sometimes misses a file: `touch` it. Check for duplicate ModuleScripts in Services (ambiguous require).
- Don't cancel a pending `start_stop_play` (wedges the tool); if wedged, user presses Play/Stop in Studio.
- Aim for a click test: dummy 30 studs in front of the player; click at `camera:WorldToViewportPoint(head)`.
- `user_mouse_input` y is ~58px higher than `UserInputService:GetMouseLocation()` y (topbar inset): to aim at a screen point from `WorldToViewportPoint`, send y-58. Check with `GetMouseLocation()` before assuming a miss is a code bug.
- A `LocalScript` created in PlayerGui from `execute_luau` (Client) runs in the real client context, so it can use the real QuickNet to fire events.
- `RoundService.getPhase()` from `execute_luau` is a stale copy: read `workspace:GetAttribute("Phase")`. Same trap for any module state.
- Scripts parented to PlayerGui are wiped when the player respawns (rounds respawn them). Put test LocalScripts in `LocalPlayer.PlayerScripts`.
- Client execute fails with "Target is not reachable" for a few seconds after Play starts; retry. Client attribute changes do NOT replicate to the server (only server->client).
- An auto-mode classifier may deny `execute_luau` scripts that look like monitoring (e.g. LogService listeners); the user must allow it in settings.
- **Admin panel** (Studio only): click ADMIN or F2. A server script can drive it by setting workspace attribute `AdminCmd` to `"cmd|arg#uniqueNumber"` (commands in `AdminService`). Useful: `noend|` (round cannot end), `ai|3`, `dummy|x,y,z`, `role|Doom`, `bleed|Severe`, `injure|Arm`, `clearbots|`, `doombots|3` (AI Doombots at the DoomHatches, button "Spawn 3 Doombots"). Clearing AI soldiers while you are Doom makes Doom win (no survivors), so turn `noend` on first.
- `screen_capture` moves the camera (high, looking down); reset with `CameraType=Custom` + `CameraSubject=Humanoid` or restart Play before aiming with the mouse tool. Cover in the arena (pillars, barricades) blocks shots: check line of sight before blaming code.
- Soldier AI has no pathfinding: it spawns on a ring around Doom and strafes.

## More lessons (end of 2026-12-03 session)
- `user_keyboard_input`/`user_mouse_input` drive the REAL client (Input Action System, JumpRequest, UIButtons all fire). Sample state from a `LocalScript` placed in `LocalPlayer.PlayerScripts` that writes to a StringValue; tool call latency (~1 s) is larger than most abilities.
- Each Studio edit needs the file touched (Argon) and a Play restart for server modules; client modules also need a restart.
- Admin tests: set workspace attr `AdminCmd` ("cmd|arg#n"). Turn on `noend` first; clearing AI soldiers while you are Doom ends the round (Doom wins).
- 3 AI soldiers kill 10000-HP Doom in about a minute (placeholder HP). Raise `Config.Bots.AiSpreadMult` to make them harmless during ability tests.
- Cover blocks shots: pick open ground or check line of sight before blaming code.
- (2026-12-05) A test `Script` that calls a service owns the threads that call starts (e.g. ConversionService's countdown): `script:Destroy()` kills them silently. Keep test scripts alive.
- (2026-12-05) Studio was in device emulation (TouchEnabled true, touch buttons visible). `user_mouse_input` clicks do NOT reach GUI buttons there (existing touch buttons do not fire either); test the code path another way.
- (2026-12-05) Holding Space fires repeated JumpRequests: it toggles double-tap flight off again. Double-tap, then hold W. Doom flight runs out of fuel in ~5 s.
- (2026-12-05) Bodies die fast in tests: sample in the SAME call as the kill (or from the test Script), or you read the next character. Admin dummies are anchored and removed on death: clone `StarterPlayer.StarterCharacter` + `CombatService.register` for a test body.
- (2026-12-05) Network sim: `settings().Network` (In/Outbound MinDelayMs, JitterMs, LossPercent; persists across sessions, read it first). User leaves IN 150/70/0.5 OUT 180/90/0.5 on. Under it, server-side positions of client-owned characters arrive ~2 s after the client's ability request: never assume "request first, movement second".
- (2026-12-05) A LocalScript probe's `workspace:SetAttribute` stays on the CLIENT (no replication up): read it with a Client execute. Two `execute_luau` calls in one message ran one after the other, not in parallel: put watchers in a LocalScript before sending input.
- (2026-12-05) Doombot fallback spawn was inside a castle voxel wall (dash looked broken). Check `Raycast` around a spawn before blaming movement code.

## Recipes added on night 2 (2026-12-06)
- **Set up a role fast** (Server execute, waits between): `noend|#n`, `phase|Prep#n`, `role|Doom#n`, `phase|Combat#n`, `god|#n`, `cooldowns|#n` (Doom cooldowns + fuel + Overload), `hero|Spider#n` (works in Combat), `ai|3#n`, `doombots|2#n`. `clearbots|` while you are Doom ends the round (Doom wins) even with noend.
- **Teleport on the server**: a temporary `Script` in ServerScriptService that requires the REAL `AntiCheatService`, calls `teleported(ch)` in a loop and `PivotTo` once (the admin `tp` only knows named points: survivor, doom, center, lobby).
- **Watch a character**: client `_G.camLoop = RenderStepped:Connect(...)` setting a Scriptable camera every frame (disconnect before the next one; reset with CameraType Custom + CameraSubject).
- **Catch client events** the capture is too slow for: a LocalScript in `PlayerScripts` that counts / logs into a StringValue (e.g. Explosions arriving with their `Fx` attribute), then read the value.
- **Check a clip pose frame-exact without Play**: Edit-mode R6 dummies (`Players:CreateHumanoidModelFromDescription(desc, R6)`, HRP anchored, coloured limbs), `mot.C0 = mot.C0 * (rot0:Inverse() * Clips.pose(clip, joint, t, mirror) * rot0)`; read arm directions `torso.CFrame:VectorToObjectSpace(-arm.CFrame.UpVector)` (-Z = forward) when the picture is ambiguous. Require a CLONE of the module parented next to the original (a parentless clone cannot `require(script.Parent...)`).
- Edit-mode particles do not simulate reliably: judge particles in Play. A test wall: anchored part 40 x 120 x 3, 5.5 studs in front of the camera look.
- Dark avatars look black in Edit captures (backlight): use Neon or a Play capture.
