# DOOMSDAY PROTOCOL — Project Instructions

## Project Overview
Asymmetrical Roblox boss-fighting game. One Doom Lord vs. a team of Heroes 
defending a destructible castle. Core systems: voxel destruction, limb-based 
combat, Doombot AI, server-authoritative logic.

## Architecture Rules
- Server-authoritative: all combat, destruction, economy logic server-side.
- Use QuickNet (not RemoteEvents) for client-server communication.
- All time-based systems must use `dt` (frame-safe).
- Anti-cheat: server validates all client claims (damage, destruction, position).

## Folder Structure
- `src/server/` — ServerScriptService services
- `src/shared/` — ReplicatedStorage shared modules/configs
- `src/client/` — Client controllers
- `obs/GDD/` — Game Design Document (read this first for context)
- `obs/Plans/` — Implementation plans (one file per step)

## Workflow
1. Read `obs/GDD/DOOMSDAY-PROTOCOL-GDD.md` before planning.
2. Write plans to `obs/Plans/` (one file per step, wikilinked).
3. Execute one step at a time, referencing the plan file.
4. Update the plan file with "Status: Complete" when done.

## Coding Standards
- Luau, module-first architecture.
- No `wait()` in gameplay logic; use task-based scheduling.
- Keep CLAUDE.md under 200 lines (per official guidance).
## Session Continuity
- Start of session: read `obs/Doom/CURRENT-TASK.md`, then only the topic you need: GDD facts in `obs/Doom/GDD-Notes/00-Index.md` (the Complete GDD is the source of truth), code how-tos via `obs/Doom/HOW-IT-WORKS.md`. Do not read the whole vault.
- End of each work chunk: overwrite CURRENT-TASK.md; add a bullet to `obs/Doom/Log/<today>.md` (create it and add its line to `obs/Doom/SESSION-LOG.md` if new). Put new how-to knowledge in the matching `Notes/` file.
