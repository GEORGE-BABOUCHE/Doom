# 08b — Clip set (authored in Blender)
Part of [[08-POLISH-RUN-2]]. Principles: key poses first (contact / down / passing / up for cycles), anticipation -> strike -> follow-through for one-shots, arcs, eased timing, overlap on head/arms. Review every clip with a frame strip before export.
- Locomotion: idle (generic, Doom, Hulk), walk + run fwd/back/left/right (shared normalized phase, rate by speed), sprint, jump, fall, land.
- Flight: hover, fly (Doom fist-forward, Iron arms back), Downed crawl + idle, slide.
- One-shots: Punch (mirrored), Strike (hammer), StrikeL (shield bash), Throw, Thrust, Raise, Flex/roar, Slam, Clap, Shoot, Cast (chains), Blast, grenade throw, reload, stagger.
- Holds: laser brace, block, web swing, revive/heal channel.
- Integration: CharacterAnim keeps directional weights + runtime layers; replaces sine poses + actionPose.

Status: Complete (2026-12-06 night 2). Details: Notes/Animation.md, Notes/Vfx.md.
