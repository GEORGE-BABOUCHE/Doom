# Current Task (2026-12-06, overnight polish run 2)
**Read first:** this file, then only the note you need ([[HOW-IT-WORKS]], [[00-Index]]). Complete GDD is the source of truth; overrides in [[Decisions]]. Art direction: CARTOON = every part SmoothPlastic + flat role colours, NO textures (palette in Notes/Map.md). Plan of this run: [[08-POLISH-RUN-2]].

## State (night 2: user asleep, "every animation in Blender, IK feet, props, VFX, UI in Penpot, polish")
- **Animations from Blender** (Notes/Animation.md): 39 clips authored on the user's Blocky Rig (`art/doom_anims.blend`, scripts `art/tools/clips_*.py`), baked to `Shared/AnimData/*`, played by `Client/CharacterAnim` (directional walk/run, idles per style, jump/fall/land, hover/flight, slide, downed crawl, all one-shots, holds). No uploaded Animation assets.
- **Foot IK** (stairs verified on Doom) and **Spider prone wall crawl** (body flat on the wall, limbs planted + stepping in diagonal pairs, seen by every client; verified on camera).
- **Modelled props** (Blender -> parts, `Shared/Props`): rifle, grenade, Captain shield, Thor hammer, Doom mask (Doom + Doombots), Iron helmet, Spider eyes, medkit (in the hand while a Soldier heals). Thrown shield / hammer / grenade are drawn as the models (verified on camera). Doombots use Doom's idle + green effects.
- **VFX** (Notes/Vfx.md): `Client/Vfx` per-character effects, green Doom laser from the eyes, cartoon explosions, auras, jets, shield bubble, dust; Doom HUD bars recoloured purple -> green.
- **UI redesign in Penpot** (design only, Notes/UI-Penpot.md has the spec + file link): DONE = style guide (3 boards: colour/type, components, ability-slot states) + 01 Soldier HUD (checked: reads like a shipped HUD). NOT DONE = 02 Hero, 03 Doom, 04 Doombot, 05 Mobile, 06 Lobby, 07 Hero Select, 08 Round End, 09 Feedback (all specified in the note). Blocker: the Penpot plugin freezes 5-10 min after calls that create text. (Kill-feed "Doombot 2" text fixed to #5AFF82. A Doom HUD started as a clone of the Soldier board was removed: Penpot froze listing its text.)
- In-game HUD small fixes: Doom bars / kill feed / win text green instead of purple, Survivors blue; the "PREPARE" word no longer covers the Soldier hero picker.
- Place SAVED (Roblox version 149, plain save, not published). Studio == disk for every changed script (Argon still disconnected).

## NEXT
The full prioritized to-do list is [[Backlog]] (P1: Penpot boards 02-09, re-tune VFX once the textures are uploaded, 2-player test, rebuild the HUD from the approved design). Asset how-tos: [[Art-Pipeline]]; tool quirks: [[Tools-MCP]].

## WAITING for the user
- **Upload the toon particle textures** `art/vfx/*.png` (12 files, preview `_sheet.png`), then paste the ids into `Vfx.TEX` (keys match the file names). Until then built-in Roblox textures stand in.
- **Props as real meshes (optional)**: `art/props/props.glb` (all props, bevelled) could not be uploaded: the MCP upload folder is not approved (Assistant Settings -> MCP Permissions). In game the same models are rebuilt from parts, so nothing is broken.
- Feedback on: clip feel (timings live in `art/tools/clips_*.py`), wall crawl, VFX strength/colours, Penpot boards.
- Team Create: script edits were pushed by API; if Studio shows pending script Drafts, commit them before publishing. `save_place` reported the last state saved (v149, then NotNeeded).
- `art/doom_anims.blend1` (3.7 MB Blender backup) sits in the repo: delete it or add `*.blend1` to .gitignore.
- Publish when happy.

## Known gaps / unverified
- One-shot clips: poses checked frame-exact on edit-mode dummies (incl. the mirrored left punch) and in Blender; act VFX run with no console errors for Doom + all 5 heroes, but both are too fast for screenshots: watch them in Play.
- Seen on camera: Doom shield bubble, Overload aura, flight jets, AI soldiers + Doombots. Not seen: the hero ult auras; the wall crawl from a SECOND client (needs a 2-player test). Running IK on stairs is reduced (30 %) by design.
- Console: `rbxassetid://203785492 ... Asset type does not match` x3 at start (predates this; cause unverified).

## Test gotchas (save time)
- **Argon is disconnected**: edit disk, then mirror into Studio: small edits = an edits JSON applied by a find/replace snippet or `multi_edit` (Edit DataModel only, not during Play); new files = `node art/tools/mkpush.js <files>`; compare `#Source` (CR stripped) with `tr -d '\r' < f | wc -c`.
- Blender MCP: each call is a fresh namespace: `exec(open(r".../art/tools/r6lib.py").read())` first. Save with `bpy.ops.wm.save_mainfile()`.
- Penpot MCP: keep calls small (<25 shapes); a huge script froze the plugin for 30+ min.
- Admin from a server execute: `workspace:SetAttribute("AdminCmd", "hero|Spider#n")` (noend, phase|Prep/Combat, role|Doom, god, cooldowns, tp|survivor). Server teleports need a real Script calling `AntiCheatService.teleported`.
- Screenshots in Play: a client RenderStepped camera loop in `_G.camLoop`; effects shorter than ~0.5 s are missed by the capture delay.
- Older gotchas: Notes/Studio-testing.md.
