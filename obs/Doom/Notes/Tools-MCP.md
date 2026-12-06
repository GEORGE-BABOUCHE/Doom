# Tools (MCP servers, agents) + useful resources, 2026-12-06
Testing recipes: [[Studio-testing]]. Asset pipeline: [[Art-Pipeline]].

## Roblox Studio MCP
- Studio id changes when the place is reopened: `list_roblox_studios` first. Place "Project Doom" (placeId 104417119878454, universe 10780859186, Team Create, owner user 727234967).
- **Argon is disconnected** (server runs on :8000, the Studio plugin never clicked Connect). Every script change must be mirrored by hand:
  - small edits: apply the same exact find/replace on disk (node script) and in Studio (`multi_edit`, Edit DataModel only, fails during Play) or with an execute_luau snippet that does plain `string.find(s, old, 1, true)` replacements from a JSON list (one call for many files);
  - new / regenerated files: `node art/tools/mkpush.js <files>` prints a snippet; paste it into execute_luau (Edit);
  - verify: Studio `#Source:gsub("\r","")` vs disk `tr -d '\r' < f | wc -c` (BYTES: JS `.length` differs on files with emoji / "·").
  - Pushing big generated data costs a lot of context; a subagent pushing 65 KB used ~200K tokens. Reconnecting Argon removes all of this.
- `execute_luau` runs in its own module context (a `require` there is a separate copy; drive services from a real Script). Module edits need a Play restart.
- `save_place` saves a Roblox version (not a publish); "NotNeeded" after script-only edits in Team Create. Script edits made by API may need committing as Drafts if collaborative editing is on.
- Open Cloud: `asset:read` + `asset:write` ARE granted; uploads still fail until the user approves an upload folder (Assistant Settings -> MCP Permissions). Never copy files into another folder to get around it.
- Useful: `user_keyboard_input` / `user_mouse_input` drive the real client; `screen_capture` has ~0.5 s latency (fast effects are missed); `get_console_output` after each test.

## Blender MCP (Blender 4.5 LTS, addon 2.2)
- Each `execute_blender_code` call is a fresh namespace: `exec(open(path).read())` the helper files every time.
- `look`: `mode="frames"` + `frames=[...]` + `view=[x,y,z]` + `target=["Torso"]` + `distance` for clip strips; `mode="angles"` + `shading="material"` for props; `image=<png path>` shows a file (texture sheets).
- Save the .blend after changes (`bpy.ops.wm.save_mainfile()`); the file was unsaved when the session started.
- Generators (Tripo, Hunyuan, Hyper3D...) and asset libraries are OFF in the addon: everything is modelled by script.

## Penpot MCP
- Needs the Penpot tab open with the MCP plugin connected. `high_level_overview` once per session.
- **Freezes 5-10+ min after calls that create or read lots of text** (a 100-shape script, or listing every text of a 100-shape board). Keep calls < ~25 shapes; `clone()` of a whole board is fast; test with `return 1` before continuing. `export_shape` fails with "Input Bit Array is empty" while it is busy.
- File: https://design.penpot.app/?screen=workspace&team-id=5b5434ad-cdfe-80c3-8009-0e0c7c7b12c5&file-id=7d5e2cb5-c062-80eb-8009-0e0c9c2f25d0 (pages "00 Style Guide", "01 Soldier HUD"; "Page 1" has a test square).
- `storage` (helper library) is lost when the tab reloads.

## Subagents
- Worth it for separate tools (Penpot designer, a pusher) or web research; never two agents on Studio or Blender at once. They can stop on the account's usage limit: resume them with SendMessage instead of starting a new one.

## Resources
- UI research sources actually read: listed in [[UI-Penpot]] (gameuidatabase.com answers 403 to fetches; videos cannot be watched).
- Roblox built-in particle textures (offline, no upload): `rbxasset://textures/particles/*` (list in [[Art-Pipeline]]).
- Roblox APIs this build leans on: `Motor6D.Transform` (written in PreSimulation), `ParticleEmitter` (`Shape`, `Orientation`, `EmissionDirection`, `:Emit`), `Trail`, `Explosion.Visible`, `Highlight`, `Material.ForceField`, `SpecialMesh` (Sphere), `CFrame:Lerp`, `HumanoidDescription` R6 dummies for previews.
- Fonts chosen for the redesign (Penpot + Roblox): Luckiest Guy (display), Roboto Condensed (UI).
- Rig: Blocky Rig (user's), see [[Art-Pipeline]]. Rig importer plugins installed in Studio: "RBXMonkey (formerly Blender Animations)" and Argon / Rojo 7.7.1 (not used for clips: clips are data).
