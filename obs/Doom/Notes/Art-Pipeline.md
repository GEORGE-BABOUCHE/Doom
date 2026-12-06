# Art pipeline (Blender -> game), 2026-12-06
Runtime side: [[Animation]] (CharacterAnim, clips, IK, wall crawl), [[Vfx]] (effects). This note = the `art/` folder and how to make new assets. Tool quirks: [[Tools-MCP]].

## Folder `art/`
- `doom_anims.blend`: the user's **Blocky Rig** (armature "Blocky Rig") + every clip as an Action (fake user) + collection **Props** (all props spread along +X, x = 40..72) + 3 head references (HeadRef1-3). `.blend1` = Blender's auto backup.
- `anim_export.json`: baked clips (merged on every export). `props/`: `props.glb` (all props, bevelled, ready to upload), `props_prims.json` (primitive list for the part rebuild), `props_spec.json` (bbox per mesh). `vfx/`: 12 toon particle PNGs + `_sheet.png` preview (not uploaded).
- `tools/`:
  - `r6lib.py`: R6 mode, posing helpers (`key`, `P`, `clip`, `mirror_pose`), exporter (`export`, `check_rest`). Exec it first in every Blender MCP call.
  - `clips_loco.py` (locomotion, idles, air, flight, slide, crawl), `clips_act.py` (one-shots + holds), `clips_wall.py` (Spider WallIdle / WallCrawl): `build_all_*()` rebuilds them.
  - `gen_animdata.js [names]`: anim_export.json -> `src/ReplicatedStorage/Modules/Shared/AnimData/<Clip>.luau`.
  - `props.py` + `props_build.py`: prop helpers + definitions (`build_all()`); `gen_props.js`: props_prims.json -> `Shared/PropData.luau`.
  - `vfx_textures.py`: draws the toon textures with numpy (`build_all()`).
  - `mkpush.js <files>`: prints an execute_luau snippet that writes repo files into Studio (Argon is off).

## The rig (Blocky Rig) in R6 mode
- Bendy rig with IK, elbows, knees, bendy torso, head stretcher, 3 heads. `r6_mode()` mutes IK / copy / transform / limit constraints, locks Lowerarm/Lowerleg/Hand/Foot/Uppertorso/Hips/Head.001, hides "Man Head" + "Woman Head". Only these bones are keyed: **Lowertorso** (root, loc + rot), **Head**, **Upperarm.R/L**, **Upperleg.R/L**.
- Units: 1 Blender unit = 1 stud, feet at z = 0, torso centre z = 3. The rig faces **+Y**. Axes Blender (x, y, z) -> Roblox (x, z, -y).
- Pivots differ from R6 (Blender arm pivot = arm centre, R6 = inner edge; Blender hip = leg centre, R6 = outer top). The exporter bakes that offset into the pose (WYSIWYG). `check_rest()` must return `{}`.
- R6 joint constants used by the exporter (part0, part1, C0, C1): standard R6 (RootJoint/Neck rotation (-1,0,0, 0,0,1, 0,1,0); Right Shoulder C0 (1,0.5,0) C1 (-0.5,0.5,0); Left Shoulder C0 (-1,0.5,0) C1 (0.5,0.5,0); Right Hip C0 (1,-1,0) C1 (0.5,1,0); Left Hip C0 (-1,-1,0) C1 (-0.5,1,0)).

## Make or change a clip
1. Blender MCP: `exec(open(r"...\art\tools\r6lib.py").read())`, then the clip file, `r6_mode()`, then the clip function (e.g. `punch()`).
2. Angles are Roblox `CFrame.Angles(rx, ry, rz)` in degrees in the PARENT part's axes: limbs `rx > 0` swing forward, right limbs `rz > 0` out, left limbs `rz < 0` out; root `rx < 0` leans forward, `y` = up offset; head `rx > 0` looks up. `P(root, head, rArm, lArm, rLeg, lLeg)` keeps the legs planted against the torso lean (`comp=False` for flight/slide/crawl).
3. Loops: the first key must be a full pose at frame 0 (repeated at the end, cycles modifier). `cycle_keys(half, n)` mirrors the first half for the second. Quaternion keys take the shortest arc: add an in-between key to force a long swing (see `strike()`).
4. Preview: `show("Name")` then the MCP `look` tool, `mode="frames"`, `target=["Torso"]`, `distance` ~ 9-13.
5. `export(["Name"])`, `bpy.ops.wm.save_mainfile()`, then `node art/tools/gen_animdata.js Name`, push the module to Studio (see [[Tools-MCP]]).
6. New clip names must be wired in CharacterAnim (`ACT_CLIP`, hold names, or a style variant `<Style><Clip>` such as `HulkFlex`, `DoomIdle`).
- Slow clips: `clip(..., fps=10)` (length must divide by the bake step). Cycles carry `stride=` (studs per cycle at rate 1) for speed matching.
- Check a pose without Play: Edit-mode R6 dummy, `C0 = C0 * (rot0:Inverse() * Clips.pose(clip, joint, t, mirror) * rot0)` (see [[Studio-testing]]).

## Make or change a prop
1. Blender: exec `props.py` + `props_build.py`, add a `build_x()` with `box / cyl / ball / torus / star` (Roblox coordinates relative to the prop's attach point, offset by `OFFSET[prop]` only for viewing), `build_all()`.
2. `dump_prims()` (PRIMS -> `art/props/props_prims.json`, viewing offset removed), then `node art/tools/gen_props.js` -> `Shared/PropData.luau`. `export_glb()` rewrites `art/props/props.glb` for a mesh upload.
3. Attach in game: Costumes kit `models = { { name, limb, at, rot, prefix } }` (server) or `Props.attach(name, limb, offset, scale, parent, prefix)` (client).
- Part rebuild limits: no bevels, torus = ring of blocks, star = disc + 10 wedges, ellipses = SpecialMesh spheres.

## Particle textures
- `vfx_textures.py` -> `art/vfx/<name>.png` (white on transparent, tinted by ParticleEmitter.Color). Built-in stand-ins until uploaded: `rbxasset://textures/particles/` + `smoke_main.dds`, `sparkles_main.dds`, `fire_sparks_main.dds`, `fire_main.dds`, `forcefield_glow_main.dds`, `forcefield_vortex_main.dds`, `explosion01_shockwave_main.dds`, `explosion01_core_main.dds`, `explosion01_smoke_main.dds`, `SquareParticle.png` (list read from the local Roblox install).
- Blender image pixels are bottom-up: `v > 0` is the TOP of the PNG.
