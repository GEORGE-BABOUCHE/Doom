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
- **Admin panel** (Studio only): click ADMIN or F2. A server script can drive it by setting workspace attribute `AdminCmd` to `"cmd|arg#uniqueNumber"` (commands in `AdminService`). Useful: `noend|` (round cannot end), `ai|3`, `dummy|x,y,z`, `role|Doom`, `bleed|Severe`, `injure|Arm`, `clearbots|`. Clearing AI soldiers while you are Doom makes Doom win (no survivors), so turn `noend` on first.
- `screen_capture` moves the camera (high, looking down); reset with `CameraType=Custom` + `CameraSubject=Humanoid` or restart Play before aiming with the mouse tool. Cover in the arena (pillars, barricades) blocks shots: check line of sight before blaming code.
- Soldier AI has no pathfinding: it spawns on a ring around Doom and strafes.

## More lessons (end of 2026-12-03 session)
- `user_keyboard_input`/`user_mouse_input` drive the REAL client (Input Action System, JumpRequest, UIButtons all fire). Sample state from a `LocalScript` placed in `LocalPlayer.PlayerScripts` that writes to a StringValue; tool call latency (~1 s) is larger than most abilities.
- Each Studio edit needs the file touched (Argon) and a Play restart for server modules; client modules also need a restart.
- Admin tests: set workspace attr `AdminCmd` ("cmd|arg#n"). Turn on `noend` first; clearing AI soldiers while you are Doom ends the round (Doom wins).
- 3 AI soldiers kill 10000-HP Doom in about a minute (placeholder HP). Raise `Config.Bots.AiSpreadMult` to make them harmless during ability tests.
- Cover blocks shots: pick open ground or check line of sight before blaming code.
