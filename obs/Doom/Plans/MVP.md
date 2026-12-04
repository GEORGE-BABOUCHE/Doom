> SUPERSEDED: describes the old v0.4 MVP (Hero vs Doom Lord waves). Current state: [[CURRENT-TASK]] and [[Combat]].

# MVP (placeholder assets)
Back to [[00-MASTER-PLAN]]. Steps 1-5 are built; economy (Step 6) deliberately skipped.

**Status:** Playable solo. Verified in Studio: HUD, hold-to-fire with tracer, hero spawns in the courtyard, red Doombots enter through the back gate and attack, hero kills bots, rounds loop.

## How to play
- Studio Play, solo: you are a Hero. Prep 45s, then Combat 600s. Hold LMB to shoot. Survive until the timer ends (Heroes win) or protect the red keep. All heroes dead or keep destroyed = Doom Lord wins.
- 2+ players: one becomes the Doom Lord (purple, 2x size, spawns outside the back wall). Q = smash (AoE, breaks walls), E = summon 5 bots, LMB = shoot. Doom Lord HP bar shows for everyone.
- Studio-only: G = blast a wall (`Debug.Blast`).

## Placeholder assets
Castle = 5 brick boxes + red keep (`VoxelService/TestCastle`, `Config.Voxel.TestCastle`), Doombots = red default R15, boss = scaled purple R15, HUD = plain Frames (`Client/Hud.luau`), tracer = neon cube.

## Known gaps
Not tested with 2+ players (Doom Lord role, boss HP bar, boss scale). No sounds, no animations for attacks, no weapon models, no Hero classes, no economy, no wall collapse/rebuild, no spectate camera after elimination.
