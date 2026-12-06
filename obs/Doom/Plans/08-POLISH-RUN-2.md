# 08 — Overnight polish run 2 (2026-12-06 night)
User request (asleep, "don't stop to ask"): every animation authored in Blender on their Blocky Rig, IK footing, Spider prone wall-crawl (IK), modelled props (rifle, grenade, Captain shield, Thor hammer, Doom mask, ...; no map destructibles), VFX for everything matched to each character (Doom = green lasers), own particle textures (NOT uploaded, user verifies at the end), UI redesign in Penpot only, then a full recheck.

## Decisions taken alone (ultra pushback, report at the end)
- Clips are DATA (Blender -> baked JSON -> Luau module) played by CharacterAnim, not uploaded Animation assets: no upload/ownership step, works for NPCs, keeps the existing layer blending. Source of truth = `art/doom_anims.blend` + `art/tools/*.py`.
- Runtime layers stay in code because a keyframe cannot know the target: aim pitch, head look, recoil kick, web-anchor arm, foot IK, wall-crawl limb targets.
- Props: one GLB -> ONE Model upload (fewest permanent assets). Fallback if the upload folder is refused: keep part props, leave the GLB for the user.
- Particle textures: PNGs in `art/vfx/` (not uploaded); in game a swap table uses built-in `rbxasset://` particle textures until the user uploads.
- UI: designed in Penpot only (as asked), not imported.

## Steps
1. [[08a-anim-pipeline]] — R6 mode on the rig, exporter, runtime sampler, proven with an asymmetric test pose.
2. [[08e-props]] — model + upload props early (moderation runs while clips are authored).
3. [[08g-ui-penpot]] — background agent: research + Penpot boards.
4. [[08b-clips]] — author the clip set, integrate into CharacterAnim (directional blend kept).
5. [[08c-ik-feet]] — R6 foot IK.
6. [[08d-spider-crawl]] — prone wall crawl, planted limbs.
7. [[08f-vfx]] — per-character VFX + textures.
8. [[08h-recheck]] — full replay of every role, notes, CURRENT-TASK.
