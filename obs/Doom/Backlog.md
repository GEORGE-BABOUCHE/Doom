# Backlog (what still needs doing, by priority)
Living list: tick items off here, put the live state in [[CURRENT-TASK]]. Written 2026-12-06 after polish night 2. How-tos: [[Art-Pipeline]], [[Tools-MCP]], [[Animation]], [[Vfx]], [[UI-Penpot]].

## P1: finish what the user asked for
- [ ] **Penpot boards 02-09** (Hero, Doom, Doombot, Mobile, Lobby, Hero Select, Round End, Feedback). The spec for each is in [[UI-Penpot]]. Done so far: style guide (3 boards) + 01 Soldier HUD. Approach that works: `clone()` the Soldier HUD board (fast, no new text layout), recolour fills and hide/show shapes, change only a few strings per call; never list all text of a 100-shape board in one call (froze). If a call freezes: `return 1` until it answers, then continue.
- [ ] **User uploads `art/vfx/*.png`** -> paste the ids into `Vfx.TEX` (Client/Vfx.luau). Then RE-TUNE sizes / transparency: the toon PNGs are solid shapes, the built-in stand-ins are soft, so particles will look bigger and harder. Check every effect once in Play.
- [ ] **2-player test**: Spider wall crawl as seen by the OTHER client (it is detected from `root.UpVector.Y < 0.55` and no `SwingAnchor`), other players' clips / VFX / rifle tracers, Doom priority draw, lobby + death flow.
- [ ] **Rebuild the in-game HUD from the Penpot design** once the user approves the boards (Hud.luau, RoundController, TouchControls). Fonts `Enum.Font.LuckiestGuy` + `Enum.Font.RobotoCondensed` (check the bold weight via `Font.new(...)` / FontFace).
- [ ] Optional: user approves an MCP upload folder -> upload `art/props/props.glb` (one Model asset) -> swap the part-built props for MeshParts (keep `Shared/PropData` offsets; the GLB was exported with each prop at its attach point).

## P2: polish (animation)
- [ ] Clip feel pass with the user's feedback (timings live in `art/tools/clips_loco.py` / `clips_act.py`).
- [ ] Missing clips worth adding: hit flinch (small, additive on top), victory / defeat poses for the round end, Doom laser charge-up (anticipation before LaserUntil), reload (code bob today), sprint (Run at 1.45x today), heavy Doom walk (slower cadence than Run), per-hero idles (Captain shield stance, Thor hammer on shoulder, Iron hover idle), Spider web-swing body pose (only the arm is code today).
- [ ] Footstep sounds on clip contact frames (phase 0 and 0.5 of Walk/Run).
- [ ] Thrown hammer orientation was reasoned, not checked close up (Vfx decorate: `CFrame.Angles(-pi/2, 0, 0)` on the server disc).
- [ ] Bandage use shows the medkit too (MedicalService sets only HealProgress): add a kind attribute if a bandage roll prop is wanted.

## P2: polish (VFX / UI)
- [ ] Hero ult auras (WorldUntil, StormUntil, PeakUntil, RallyUntil, MaxUntil) never seen on camera.
- [ ] Iron Man core laser / Hulkbuster beam are server neon parts: restyle like Doom's laser (cyan glow + white core) via an `Fx` tag. Doombot small beam: green tracer only.
- [ ] X-ray has no visual effect of its own (check Doom/Doombot controllers).
- [ ] Kill feed uses the emoji 💀 (Hud.luau `feed`): replace with a drawn icon (UI-Penpot spec).
- [ ] Muzzle flash light (a short PointLight) for night areas.

## P2: tech
- [ ] **Reconnect Argon** (user: Argon plugin -> Connect). Without it every script change is pushed by hand (costly: a subagent pushing 65 KB of clip data used ~200K tokens).
- [ ] Performance on mobile: CharacterAnim blends clips + 2 IK rays per character, Vfx does 1-2 rays per character per frame. If needed: skip IK beyond ~80 studs, update far characters every other frame, cache clip samples.
- [ ] Console warning `rbxassetid://203785492 ... Asset type does not match` x3 at start: cause unknown.
- [ ] Nothing committed for two nights (user never asked). `art/doom_anims.blend1` (3.7 MB Blender backup): delete or add `*.blend1` to .gitignore.

## P3: carried over from night 1
- [ ] Ambience loops (wind, torches), saved sound settings.
- [ ] Phase 7 product decisions from the user: battle pass, Robux products, Doom priority caps.
- [ ] Test the tutorial on a PUBLISHED place with a fresh account.
- [ ] Not wired: hero-queue boost, X-ray assist payouts, Doom survival bonuses, battle-pass XP. Movement guard v2 is horizontal only and never kicks. Damage to Doombots counts as damage to Doom.
