# Audio (2026-12-06)
Before this the game had NO sounds except Roblox's default character sounds (footsteps, jump, land, swim).

**`Client/Sfx.luau`**: one table `DEFS` (name -> id, volume, optional `len` cut-off, `speed`, `gap` = min seconds between plays of the same key), `Sfx.play(name, where?, key?)` (BasePart = follows it, Vector3 = at that point, nil = 2D), `Sfx.loop(name, part)` (returns the Sound; Destroy to stop). All sounds go through SoundGroup `SoundService.Sfx` (volume 0.8; a settings slider can drive it). Playback speed varies ±7 % so repeats do not tire. 3D roll-off 12..320 studs.

| Name | Id | Trigger |
|---|---|---|
| Shot | 113450029049580 (Semi auto rifle gunshot) | local shot (CombatController, instant); other soldiers via ShotSeq (CharacterAnim) |
| Hit / HeavyHit | 132504023010884 / 79476956608476 | a combatant's `Hp` drops (CharacterAnim); Heavy = drop >= 20 % of MaxHp; gap 0.12 / 0.5 s |
| Swing | rbxasset swordslash.wav | Punch / Throw / Thrust one-shots |
| Slam | 79476956608476 | Slam / Clap |
| Blast / Explosion | 138533090376585 | Doom Blast (Act); any `Explosion` instance added to workspace (grenades) |
| Debris | 9118690959 (ProSoundEffects Rocks Movement) | with Blast / Slam / Explosion |
| Chains | rbxasset unsheath.wav | Doom Chains |
| Zap | 136548656069038 (cut to 0.45 s) | Iron M1 / Spider Web Shooters (Shoot) |
| LaserLoop | 126321934365548 | looped while `LaserUntil` is in the future (Doom laser, Iron Core Laser) |
| Takeoff | 9113079624 (ProSoundEffects Airy Pass By) | flight starts (Mode Flight / Flying / Doombot hover) |
| Down | rbxasset uuhhh.mp3 | `Downed` set |
| HitMarker | rbxasset clickfast.wav | local player's `HitSeq` |
| Cash | rbxasset electronicpingshort.wav | local `RoundEarned` grows |
| Win / Lose | rbxasset victory.wav / bass.wav | Round.Result vs my side (Doom/Doombot = Doom) |
| Click | rbxasset button.wav | every GuiButton.Activated in PlayerGui |

- All ids checked with ContentProvider:PreloadAsync on 2026-12-06 (Success). Store ids are free community / ProSoundEffects uploads: if one is ever taken down, swap it in `DEFS` (search_asset, Audio, free; avoid uploads described as ripped from other games).
- **Music** (Sfx.Start): two looped tracks from `APMOfficial` (Roblox's licensed library, cannot be taken down), crossfaded 1.5 s on `workspace.Phase`: Combat = 9046506025 "Imminent Closure (Underscore C)" (Heroes & Villains album), everything else = 9043602056 "Ghost Ship (a 60)" (gothic family fantasy). Volume `MUSIC_VOL` 0.35 in SoundGroup `Music` (0.6).
- Round start: Hud plays "Slam" with the SURVIVE! / HUNT THEM DOWN pop.
- Settings: MUSIC / SOUNDS toggles at the bottom of the lobby panel (Hud; flip the SoundGroup volume, not saved).
- Missing on purpose: ambience (wind / torches), per-hero ability sounds beyond the shared kinds, UI hover sounds, saved sound settings.
