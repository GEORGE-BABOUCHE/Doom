# Phase 3 plan: downed/revive, medical items, Doombot conversion
Status: steps 1-4 DONE (see [[Combat]], [[Doombots]]); step 5 = notes. Open: Limited Flight, healing Doom's Shield, two-player tests. Defaults were not vetoed by the user.

## Decisions needed (proposed defaults)
1. **Downed trigger:** HP reaches 0 from damage/bleed -> Downed instead of dead (soldiers only, players and AI). Default: yes.
2. **Bleed-out:** downed player loses nothing further but dies after 25 s unless revived (GDD silent). Default 25 s.
3. **Revive:** 4 s channel by a teammate within 6 studs, interrupted by damage to the reviver or by moving away; revived at 30 HP, bleed cleared. Dead players cannot be revived (user decision).
4. **Doombot conversion:** a hero who dies (bleed-out or Doom finishes a downed hero) converts to a Doombot after 8 s; cap 6; 12 s rebuild after a Doombot dies; 4-ability kit; AI fallback if the player leaves or declines. Default: GDD numbers.
5. **Medkit/bandage:** Medkit +50 HP, stops all bleeding, treats limbs, 3.5 s channel, 2 uses; Bandage stops Light/Moderate, 2.0 s, 3 uses. Keys: H medkit, B bandage (all devices via `Inputs.luau`). Default: yes.

## Steps (one at a time, each tested in Studio)
1. DONE **Downed state** in `CombatService` + `Vitals` (pure, with spec): `Downed` attribute, crawl speed, bleed-out timer, hit checks keep targeting downed soldiers. Test: admin `kill` -> downed -> dies after timer.
2. DONE **Revive channel** (`MedicalService`): server-validated range/time, QuickNet event `Medical.Revive`, progress attribute for the HUD ring. Test: AI/second player.
3. DONE **Medkit + bandage** (same service): channels interrupted by damage; uses counted per round; HUD counts.
4. DONE (except Limited Flight, Shield heal) **Doombot conversion**: new team `Bot` model from the dead hero, `DoombotService` brain as AI fallback, 4-ability kit placeholders, cap + rebuild timers in Config.
5. **Notes + CURRENT-TASK + log**, update [[Combat]] and [[Rounds]].

## Not verified until a second real player joins
Revive and conversion across two clients, disconnect during channel/conversion, latency on channels.
