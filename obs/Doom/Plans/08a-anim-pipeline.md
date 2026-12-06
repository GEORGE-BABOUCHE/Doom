# 08a — Blender -> Roblox clip pipeline
Part of [[08-POLISH-RUN-2]].
- Rig "Blocky Rig" (bendy, IK). R6 mode: mute IK/copy constraints on Lowerarm/Lowerleg/Hand/Foot, never rotate Uppertorso/Hips (torso mesh rides TorsoBendy), hide Man/Woman Head. Animated bones: Lowertorso (root, loc+rot), Head, Upperarm.L/R, Upperleg.L/R.
- Axes: Blender (x,y,z) -> Roblox (x, z, -y) (rig faces +Y). Studs = Blender units, ground z=0, torso centre z=3.
- Export: partWorld = (pose.matrix * bone.matrix_local^-1) * partRest; rel = parent^-1 * child; pose P = T(-C0.pos) * rel * C1 * rot0^-1 (CharacterAnim convention: rotation + offset in parent space about the C0 pivot). Assert rest = identity.
- Data: `ReplicatedStorage/Modules/Shared/AnimData.luau` (generated), sampler in `Client/Clips.luau`.
- Done when: an asymmetric test pose (right arm up, left leg forward) shows the same in Studio as in Blender.

Status: Complete (2026-12-06 night 2). Details: Notes/Animation.md, Notes/Vfx.md.
