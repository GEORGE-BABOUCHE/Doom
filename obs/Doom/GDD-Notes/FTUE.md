# First-time experience (GDD 18): Doom-first simulated match
Scripted bot match, player is Doom, no lobby/role select/long text. Runs ONCE per account; round 1 = guaranteed Doom; round 2+ normal selection.
- 0:00-0:10 spawn in Great Hall, 3 AI survivors below. 0:10-0:25 prompt "Hold [Run] to Overdrive", smash a wall/statue. 0:25-0:45 "Aim and hold [Laser]". 0:45-1:05 "Press [Blast]". 1:05-1:30 "Press [Chains]" + punch finisher. ~1:30 Shield/X-ray prompt if not discovered.
- Then keeps playing vs a few more bots, earns first currency, victory screen ("You defeated the Survivors" + currency), flows into the real lobby with no "tutorial complete" screen. Player cannot lose.
- Bots (3-4): spread, take cover, shoot, revive each other, flee at low HP; start passive then escalate.
- Prompt rules: only the first time the situation calls for it, auto-dismiss after 3 s or on action, max 5-7 words, near the relevant input, silent failure OK, may reappear once.
