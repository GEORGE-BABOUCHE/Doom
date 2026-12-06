# How things work
One file per topic: read ONLY the one you need. Game design facts live in `GDD-Notes/` ([[00-Index]]); the Complete GDD is the source of truth. In-progress state: [[CURRENT-TASK]].

- [[Services]] — service list, loader, requires rule, client loader
- [[Config-Types]] — Config.luau layout, deviations
- [[Networking]] — QuickNet events, replicated attributes
- [[Combat]] — health model, soldier kit, Doom kit, slide, polish pass
- [[Map]] — map: ServerStorage.Maps, cloned at start, lighting folder, spawn/hatch tags (MapPoint), polish notes
- [[Audio]] — every sound: id table, triggers, how to swap an id
- [[Animation]] — Blender-authored clips (art/doom_anims.blend -> Shared/AnimData) played by CharacterAnim: directional walk/run, one-shots, holds; foot IK; Spider prone wall crawl; how to add/export a clip; costumes + modelled props
- [[Vfx]] — cartoon VFX per character (Client/Vfx.luau), server Fx tags, particle textures to upload (art/vfx)
- [[Textures]] — catalogue of the texture pack (NOT used: the style is SmoothPlastic + flat colours, palette in [[Map]])
- [[Inputs]] — Input Action System, keys per device, touch buttons
- [[Rounds]] — phases, roles, win conditions, admin hooks, lobby + deaths
- [[Economy]] — saved data (DataServiceTyped), Cash payouts, stats
- [[Voxels]] — destruction API, debris, what is missing
- [[Heroes]] — hero framework (picks, kits, modifiers, stagger), Captain America
- [[Doombots]] — player Doombots (conversion, kit), old wave bots (off), BotService solo-test AI
- [[AntiCheat]] — validators, what is missing
- [[Character-rig]] — rig, scaling, rotation gotcha
- [[Studio-testing]] — how to test in Studio/MCP + gotchas (READ before testing)
- [[UI-Penpot]] — Penpot UI redesign (design only): fonts, colour tokens, component specs, per-role layouts, mobile rules, research; style guide + Soldier HUD drawn, 02-09 not yet
- [[Art-Pipeline]] — the art/ folder: Blocky Rig in R6 mode, make/export a clip, make a prop, particle textures, R6 joint constants
- [[Tools-MCP]] — Studio / Blender / Penpot MCP quirks, pushing scripts without Argon, subagents, useful resources
- [[Backlog]] — everything still to do, by priority
