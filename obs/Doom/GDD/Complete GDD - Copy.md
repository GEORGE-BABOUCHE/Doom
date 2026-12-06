# DOOMSDAY PROTOCOL — Full Game Design Document

**Version 1.0 — December 2026**

---

## Part 1: Concept and Core Loop

## 1. Game Overview

_DOOMSDAY PROTOCOL_ is an asymmetrical multiplayer boss-fighting game on Roblox where one player controls **Doom (The Sovereign)** against the rest of the server. The opposing team consists of **Tactical Soldiers** and unlockable **Heroes** who must cooperate to defeat Doom, with a focus on large-scale battles, real-time voxel destruction, teamwork, distinct abilities, and continuous participation even after elimination.

The game is designed around the December 18, 2026 _Avengers: Doomsday_ release window while using original branding, assets, character designs, and intellectual property. Doom is overwhelmingly powerful, but the opposing team has the tools to defeat him through coordination—Heroes provide specialized abilities and high combat potential, while Soldiers provide reliable damage, mobility, healing, and tactical support.

## 2. Core Game Structure

The game follows an asymmetrical one-versus-many format. One player is selected to become **Doom** (The Sovereign) and must eliminate the opposing team before they defeat him or the round ends in his favor. Doom possesses powerful offensive abilities, advanced mobility, real-time voxel destruction, defensive abilities, crowd control, and automatic conversion of eliminated players into robotic units.

All remaining players fight as **Survivors**—either Tactical Soldiers or unlockable Heroes. Their objective is to cooperate, deal consistent damage, manage injuries, and ultimately defeat Doom. Individual Heroes can be powerful, but defeating Doom always requires teamwork.

## 3. Round Structure

1. **Lobby**: Players gather, purchase Heroes, and prepare their loadouts.
    
2. **Intermission**: Doom is selected through the role priority system, and Survivors equip their Heroes or default to Tactical Soldiers.
    
3. **Battle Begins**: Doom engages the Survivor team; Heroes use specialized abilities while Soldiers provide steady damage and medical support.
    
4. **Battle Escalation**: Doom accumulates Overload energy, voxel destruction reshapes the battlefield, eliminated players convert into Doombots, and mid-round joiners enter as Standard Doombots.
    
5. **Final Confrontation**: Survivors attempt to defeat Doom before he wipes out the remaining team.
    
6. **Rewards**: Survivors, Doom, and Doombot players earn shared currency based on performance and match outcome.
    
7. **Next Round**: Doom selection priority updates and a new match begins.
    

Survivors win by defeating Doom, while Doom wins by eliminating all Survivors or completing the round's survival objective. Exact match timers, respawn rules, and tie-breakers remain to be finalized.

## 4. Core Gameplay Identity

_DOOMSDAY PROTOCOL_ distinguishes itself through six pillars:

- **Real-time destructible voxel battlefield** that physically reshapes as the match escalates.
    
- **Active superhero team combat** with distinct Hero kits requiring coordination.
    
- **Asymmetric boss power** where one player controls an overwhelmingly strong antagonist.
    
- **Player-controlled distraction robots** (Doombots) with mini-boss abilities, keeping eliminated players active.
    
- **Fuel-gated boss destruction** where Doom's mobility and destruction are tied to a resource.
    
- **Escalating Overload boss fight** where Doom grows stronger as the match progresses.
    

---

## Part 2: Playable Roles and Combat

## 5. Tactical Soldier

Every player starts with the same free Tactical Soldier loadout, with no default Soldier classes or alternate starter kits. Soldiers are designed to be reliable, accessible, and durable—serving as the backbone of the resistance rather than competing with Heroes in raw power.

**Standard Loadout:**

- **Assault Rifle**: Automatic firearm with moderate damage (14 dmg/shot, 9 rounds/sec, 30-round mag, 2.0s reload), reliable medium-range accuracy, limited magazine capacity, and reloading; damages Doom, his Energy Shield, and Doombots.
    
- **Tactical Slide**: Activated while running to gain a quick burst of speed (0.6s duration, 4.5s cooldown), temporarily lower the player's hitbox, and preserve momentum.
    
- **Explosive**: Throwable device dealing 90 burst damage in a 10-stud radius against Doom and Doombots; 2 charges per round (or 18-second recharge).
    
- **Medical Kit**: Restores 50 HP, stops all bleeding, and treats limb injuries (3.5s channel, 2 uses); Bandage stops Light/Moderate bleeding (2.0s channel, 3 uses).
    

## 6. Medical and Injury System

Soldiers have access to medical supplies to improve survivability, with the system distinguishing between Health, Blood Loss, and Limb Injuries.

**Blood loss** occurs in varying severity tiers depending on the attack that caused it. Untreated bleeding gradually drains health, but every bleed automatically stops (clots) after a set duration so players are pressured to heal without being guaranteed to bleed out mid-chase. A bandage, tourniquet, or Medkit stops bleeding immediately.

|Bleed Tier|Trigger Source|Health Drain|Auto-Stop Timer|Treatment|
|---|---|---|---|---|
|Light|Grazing hits, debris, Doombot chip damage|1–2 HP/sec|8 seconds|Clots naturally or Bandage|
|Moderate|Direct punches, Arcane Chains, partial Blast|3–4 HP/sec|15 seconds|Bandage or Medkit|
|Severe|Laser Beam, full Energy Blast, limb loss|6–8 HP/sec|25 seconds|Tourniquet or Medkit|

Certain powerful attacks can also cause physical limb injuries:

|Injury|Gameplay Effect|
|---|---|
|Arm injury|Reduced weapon handling, higher spread, slower reload|
|Leg injury|Reduced movement speed and longer Tactical Slide cooldown|
|Severe injury|Triggers high-tier blood loss|
|Limb loss|Major permanent combat or movement impairment (reserved for rare, heavy attacks or survived lethal hits)|

Applying medical supplies takes time, has limited uses, and is interrupted by incoming damage (including Doombot chip hits), forcing players to use cover. Soldiers can also revive downed teammates (4-second channel), reinforcing teamwork beyond raw damage output.

## 7. Heroes (Five Launch Roster)

Heroes are unlockable characters purchased with the game's shared currency and selected during pre-round intermission. Heroes are **not unique per player**—multiple players can equip the same Hero as long as the total Hero cap allows it, with non-stacking auras and shared stun immunity guardrails. Each Hero has 1 passive, 4 abilities, and 1 ultimate, with a **single life per round** (no lives system).

|Hero|Slot Cap|Primary Role Against Doom|
|---|---|---|
|Iron Man|1 per team|Aerial DPS, burst laser, Hulkbuster brawler|
|Thor|1 per team|Shield breaker and directional anti-air burst|
|Captain America|2 per team|Frontline defender, Soldier buffer, speed/damage surge|
|Hulk|1 per team|Durable tank and voxel brawler|
|Spider-Man|1 per team|High-mobility disruptor, crowd control, teammate rescue|

## Iron Man

- **Passive (Flight)**: Personal flight fuel gauge with the same contextual Flight controls as Doom, allowing aerial flanking without triggering voxel destruction.
    
- **Ability 1 (Hand Blasters)**: Rapid repulsor blasts from both palms for reliable medium-range DPS and fast Doombot clearing.
    
- **Ability 2 (Core Laser)**: Focused chest-mounted beam dealing high continuous damage (120–140 DPS over 2.5s), melts Doom's Energy Shield, and pierces Doombots.
    
- **Ability 3 (Micro Missiles)**: Locks onto Doom or multiple Doombots and fires a curved salvo of homing rockets (60–110 burst damage).
    
- **Ability 4 (Dash)**: Instant high-speed thruster burst in any direction (grounded or airborne) to dodge Doom's Laser Beam or escape Arcane Chains.
    
- **Ultimate (Hulkbuster)**: Calls down heavy orbital armor for 20–25 seconds, granting +350 separate Armor, immunity to blood loss and limb injuries, voxel-smashing punches that stagger Doom, and a heavy chest blast; ejects back to standard suit when the timer ends or armor breaks.
    

## Thor

- **Passive (God of Thunder)**: Consecutive melee hits build static charge; at full stacks, the next ability deals bonus damage to Doom's Energy Shield and arcs to nearby Doombots.
    
- **Ability 1 (Mjolnir Throw)**: Hurls the hammer in a straight line that snaps Arcane Chains, deals heavy impact damage (60–110 burst), and can be recalled on reactivation.
    
- **Ability 2 (Hammer Flight)**: Spins Mjolnir briefly (0.4s) and launches Thor rapidly in the aimed direction for 2–3 seconds with light steering and no hover; slamming into the ground or Doom triggers a small lightning shockwave.
    
- **Ability 3 (Lightning Strike)**: Calls down a fast vertical lightning bolt on a targeted location, punishing Doom mid-Flight or interrupting him while regenerating fuel.
    
- **Ability 4 (Storm Aura)**: Surrounds Thor in crackling lightning for several seconds, boosting movement speed, damaging close Doombots, and resisting Light blood loss.
    
- **Ultimate (Bifrost Slam)**: Ascends briefly before crashing down in a massive lightning pillar, dealing 220 damage, shattering Doom's Energy Shield, and briefly staggering him.
    

## Captain America

- **Passive (Super Soldier)**: Nearby Soldiers reload faster, revive downed teammates faster, and take reduced blood loss drain while staying close to Captain America.
    
- **Ability 1 (Vibranium Block)**: Raises his shield to absorb frontal damage—including Doom's Laser Beam and punches—using a stamina bar to protect teammates behind him.
    
- **Ability 2 (Shield Throw)**: Throws the shield to ricochet between up to four targets, instantly destroying weak Doombots, snapping Arcane Chains, and staggering Doom briefly.
    
- **Ability 3 (Shield Bash)**: Lunges forward with the shield raised, interrupting Doom (outside Overload) and knocking back nearby enemies.
    
- **Ability 4 (Avengers Rally)**: Triggers a short-radius aura that grants nearby Survivors temporary bonus armor and immediately stops Light and Moderate blood loss.
    
- **Ultimate (Peak Conditioning)**: Enters an adrenaline surge for 12–15 seconds, gaining sharply increased movement speed, boosted melee and Shield Throw damage, faster attack speed, and immunity to Light bleeding while granting nearby Soldiers a smaller speed and damage boost.
    

## Hulk

- **Passive (Rage)**: Taking damage fills a Rage meter that increases melee damage, grants passive health regeneration, and makes Hulk immune to Light and Moderate blood loss.
    
- **Ability 1 (Hulk Smash)**: Slams the ground to unleash a shockwave that breaks surrounding voxel terrain, flattens nearby Doombots, and briefly slows Doom.
    
- **Ability 2 (Gamma Leap)**: Charges a massive jump to cross the map, land on rooftops, or intercept Doom mid-air.
    
- **Ability 3 (Thunderclap)**: Claps both hands to send a wide shockwave cone forward, snapping Arcane Chains, pushing back Doombots, and interrupting nearby enemy actions.
    
- **Ability 4 (Boulder Throw)**: Rips a chunk of voxel ground from the arena and hurls it at high speed, giving Hulk a heavy ranged punish when Doom is airborne.
    
- **Ultimate (Worldbreaker)**: Enters peak Rage for 15 seconds, gaining 40% damage reduction, immunity to knockback and Severe bleeding, and voxel-shattering punches that stagger Doom.
    

## Spider-Man

- **Passive (Spider-Sense)**: Displays a brief directional warning right before Doom's Laser Beam, Energy Blast, Arcane Chains, or melee hits connect, granting a short evasion window; also lets Spider-Man cling to intact voxel walls.
    
- **Ability 1 (Web Swing)**: Fires a web line onto buildings, voxel structures, rubble, or Doom himself to swing or zip across the arena at high speed with smart auto-anchoring for mobile.
    
- **Ability 2 (Web Shooters)**: Fires rapid web bursts that stack a brief movement slow on Doom, interrupt Doombot healing, and temporarily bind weak Doombots.
    
- **Ability 3 (Web Bomb)**: Fires a pressurized web charge that explodes on impact, briefly stunning Doom (1.2s) to interrupt ability windups and completely immobilizing nearby Doombots for 3.5 seconds.
    
- **Ability 4 (Web Strike)**: Zips straight into a targeted enemy for an acrobatic strike that breaks Arcane Chains and bounces Spider-Man safely back into the air.
    
- **Ultimate (Maximum Spider)**: Unleashes a high-speed flurry of web-zipped strikes around Doom, heavily slowing Doom's movement and booster speed for 5 seconds while webbing down all nearby Doombots.
    

## 8. Doom — The Sovereign

Doom is the central antagonist and primary boss character, designed to feel like a walking weapon of mass destruction through mobility, destruction, precision damage, area control, defense, and battlefield domination.

**Movement System:**

- **Normal Movement**: Standard walking speed with no fuel consumption and no environmental destruction.
    
- **Overdrive (Run)**: Activated via the run input for high ground speed; destroys environmental objects on contact while consuming booster fuel (12/sec drain, ~8.3s max sprint) and stops when fuel runs out.
    
- **Flight**: Full aerial mobility that destroys environmental objects on contact; consumes booster fuel faster (20/sec drain, 5s continuous air time).
    
- **Booster Fuel**: Shared 100-unit resource between Overdrive and Flight that regenerates after a 1.5s grounded delay at 14/sec while walking or 22/sec while standing still.
    

**Main Abilities:**

- **Laser Beam**: Continuous aimed laser with slow rotation speed (giving Survivors dodge windows), dealing 90 DPS (18 dmg/0.2s) over 3.5s, carving through voxel structures, and triggering Severe bleed; 14s cooldown.
    
- **Energy Blast**: Expanding energy sphere centered on Doom dealing 65 inner / 35 outer damage, destroying surrounding structures, and triggering Moderate bleed; 16s cooldown.
    
- **Arcane Chains**: Launches magical chains that immobilize and pull trapped Heroes toward Doom and interrupt abilities; chains have 80 HP to break free; 15s cooldown.
    
- **Energy Shield**: Protective barrier with 450 base capacity (scales with 3+ Heroes) that absorbs incoming damage and breaks when depleted; prevents Doom from attacking while active; 18s cooldown on break.
    
- **X-ray Vision**: Temporarily reveals surviving players through walls and obstacles for 6 seconds on a 16s cooldown.
    
- **Robot Conversion**: Handled automatically through the elimination system rather than as a manual button.
    

**Ultimate — OVERLOAD**: Doom builds 100 Energy (+2 per Soldier hit, +4 per Hero hit, +15 per elimination, +1 per voxel cluster broken, and +1 per Doombot hit). Activating Overload lasts 15 seconds, granting +30% ability damage, +25% Energy Blast radius, 30% lower fuel drain, and stun resistance.

**Melee and Executions**: Doom's default M1 is a punch (30/30/45 combo, 0.5s swing), with the 3rd hit triggering Moderate bleed. Attacking a downed or critical-HP Hero can trigger a 1–2 second **Cinematic Execution** featuring unique finishing animations, camera transitions, impact frames, camera shake, and environmental impact effects.

---

## Part 3: Destruction, Doombots, and Map

## 9. Environmental Destruction

Environmental destruction is a core gameplay mechanic powered by real-time **voxel** destruction, evaluated during development to ensure smooth performance across PC and mobile devices.

Doom triggers destruction through Overdrive, Flight, Laser Beam, Energy Blast, and selected finishing animations. Destruction physically removes walls and structural supports, exposes hiding or healing players, opens new pathways, removes cover, and reshapes the arena as the match escalates.

**Technical optimization direction for Roblox:**

- Subdivide struck geometry dynamically via octree partitioning down to a tuned minimum voxel size (4×4×4 studs).
    
- Use greedy meshing after impacts to merge intact neighboring voxels and keep active part counts low.
    
- Pool and reuse Part instances asynchronously across frames to avoid frame spikes.
    
- Run structural cutouts on the server for accurate hitboxes while rendering flying rubble client-side with a capped debris budget (60–80 active debris chunks per client, fading after 4–5 seconds).
    

## 10. Automatic Doombot Conversion System

Eliminated players and mid-round joiners continue participating by becoming robotic units serving Doom. Rather than snowballing the match into an unwinnable fight, Doombots are intentionally **weak** units designed as agile distractions and a reliable post-death currency loop.

**Conversion Process:**

1. A Soldier or Hero is eliminated and an 8-second conversion countdown begins.
    
2. When the timer finishes, the player spawns as a Doombot and can choose to take direct control.
    
3. If the player disconnects or does not respond within a short window, the unit defaults to AI control.
    
4. Players joining mid-round immediately enter as Standard Doombots and return to normal character selection next round.
    
5. Destroyed Doombots rebuild after a 12-second cooldown so eliminated players never sit out; a cap of 6 active Doombots at once prevents snowballing.
    

**Doombot Ability Kit (Scaled-Down Boss Toolkit):**

|Ability|Core Function|Balance Guardrail|
|---|---|---|
|Limited Flight|Short thruster hover to flank over rubble and chase wounded targets|40 fuel, 12/sec drain, 8/sec grounded regen, slower than Doom, no voxel destruction|
|X-ray|Brief 4-second short-range scan that highlights hiding Survivors and pings them for Doom|Smaller radius and 18s cooldown than Doom's scan|
|Small Beam|Short, narrow 1.5-second pulse laser dealing 20 DPS light chip damage|Low DPS, no voxel destruction, interrupts Soldier heals and revives; 7s cooldown|
|Healing|Short-range repair channel (repairs Doom, Doom's Shield, or self-repairs)|Interrupted by any damage; capped at 15 Shield/sec or 10 HP/sec over 4s; 16s cooldown; max 2 bots healing Doom simultaneously|

**Doombot Types**: **Standard** Doombots (50 HP) use the default fragile stats and four-ability kit above, while **Converted** Heroes (65 HP) retain recognizable visual traits of the eliminated Hero and receive a minor passive stat tweak (without regaining original Hero abilities).

## 11. Doom's Castle — First Map

Doom's Castle is a compact, fully intact gothic fortress arena designed as the pristine starting state for the first map, built around a 450 × 450 stud playable footprint with towers rising 120–160 studs high and an invisible flight ceiling around 220 studs so Iron Man and Doom cannot hover out of Assault Rifle range.

|Zone|Gameplay Purpose|Key Features|
|---|---|---|
|Central Courtyard|Main clash arena for the opening fight|Statues, fountains, and stone barricades providing wide open sightlines and mid-range cover|
|Great Hall & Throne Room|Massive interior chamber and Doom's spawn point|Stone pillars, upper balconies, and the throne room serving as Doom's elevated starting overlook|
|Ramparts & Watchtowers|Ring of elevated walls and 3–4 tall stone towers|High ground for Soldiers, web-swing anchors for Spider-Man, and vantage points for Heroes|
|Catacomb Tunnels|Short stone underpasses linking the courtyard to side flanks|Temporary cover for bandaging Soldiers, safe revive routes, and flank paths vulnerable to X-ray and Laser Beam|

**Spawn Points:**

- **Doom Spawn**: Elevated on the Great Hall steps or upper balcony overlooking the courtyard.
    
- **Survivor Spawn**: At the outer Castle Gatehouse and stone bridge, letting Soldiers and Heroes push into the courtyard together and take flank routes during the opening seconds.
    
- **Doombot Spawns**: Four concealed assembly hatches along the castle walls and tower roofs, letting newly converted Doombots use Limited Flight to drop straight into active fights.
    

**Voxel Destruction Boundaries:**

- **Destructible Voxels**: Castle walls, watchtower upper walls, stone pillars, throne room ceiling panels, bridges, balustrades, statues, courtyard cover, **and the outer perimeter walls/cliffside edge barriers** (making the cliffside a real kill zone).
    
- **Indestructible Anchors**: The solid bedrock floor (preventing void falls) and slim iron-reinforced tower frames so Spider-Man still has high swing points even after the stone facades are blown away.
    
- **Void Kill Zone**: Anything falling below a set Y-level (20 studs below the lowest walkable floor) triggers instant elimination and starts the Doombot conversion countdown.
    
- **Debris Budget**: Cap client-side rubble pieces (60–80 active debris chunks per client, fading after 4–5 seconds) so collapsing an entire watchtower never spikes mobile frame rates.
    

## 12. Ragdoll and Launch System

Heavy attacks cause Survivors to ragdoll briefly, and Doom can launch players off the now-destructible cliffside perimeter for an instant elimination.

|Attack Source|Ragdoll Duration|Knockback Force|Risk of Map Launch|
|---|---|---|---|
|Doom 3rd punch combo|1.5 seconds|Moderate (15–25 studs)|Low unless near cliff edge|
|Energy Blast direct hit|2.0 seconds|High (30–45 studs)|Medium if near perimeter|
|Laser Beam sustained hit|1.0 second|Low (10–15 studs)|Low|
|Hulk Gamma Leap landing|2.0 seconds|High (30–45 studs)|Medium|
|Thor Bifrost Slam|2.5 seconds|Very high (50–70 studs)|High near cliff edge|
|Doom Overload punch|2.5 seconds|Very high (50–70 studs)|High near cliff edge|

Spider-Man's Web Swing and Iron Man's Dash become literal lifesavers for recovering from a launch, while Captain America's Vibranium Block reduces incoming knockback.

---

## Part 4: Progression, Monetization, and Controls

## 13. Doom Role Selection

Doom selection uses a fair priority/chance system inspired by _Murder Mystery 2_. Every player builds selection priority over rounds they are not chosen, increasing their odds until selected, at which point their priority resets or drops so the boss role rotates fairly across the server.

## 14. Dynamic Hero Cap and Doom Scaling

Keeping roughly one Hero for every three Survivors (with no unique-Hero restriction, so duplicates are allowed) prevents small lobbies from losing all their Soldiers and lets full servers field the entire five-Hero roster.

|Total Players|Survivors vs. Doom|Max Total Heroes|Minimum Soldiers|
|---|---|---|---|
|4–5|3–4 Survivors|1 Hero|2–3 Soldiers|
|6–8|5–7 Survivors|2 Heroes|3–5 Soldiers|
|9–11|8–10 Survivors|3 Heroes|5–7 Soldiers|
|12–14|11–13 Survivors|4 Heroes|7–9 Soldiers|
|15–16|14–15 Survivors|5 Heroes|9–10 Soldiers|

Once a match reaches 3 or more Heroes, Doom receives automatic scaling buffs focused on **durability**, **fuel**, and **Overload**—rather than raw one-shot damage—so Doom survives five coordinated Heroes without making the game unfair for Tactical Soldiers.

|Active Heroes|Max HP Bonus|Energy Shield Bonus|Fuel Regen Bonus|Overload & Stun Resistance|
|---|---|---|---|---|
|0–2 Heroes|Base|Base|Base|Standard stun resistance|
|3 Heroes|+15%|+10%|+10%|+5% Overload energy gain|
|4 Heroes|+30%|+20%|+15%|+10% Overload gain, +2s stun immunity|
|5 Heroes|+45%|+30%|+20%|+15% Overload gain, +4s stun immunity|

## 15. Economy and Progression

The game uses one shared currency earned through active participation across all three roles, targeting an average payout of 180–320 shared currency per 5-minute match (doubled with the 2x Cash Pass).

- **Survivor Rewards**: 1 currency per 20 damage dealt to Doom, 35 per teammate revive, 120 round win bonus (awarded to all Survivors including late converts).
    
- **Doom Rewards**: 30 per Soldier elimination, 70 per Hero elimination, 150 bonus for a full lobby wipe, plus survival bonuses.
    
- **Doombot Rewards**: 5 per Small Beam hit, 20 per heal interrupt, 15 per X-ray assist or repair channel completed.
    

**Progression Loop**: Play matches, earn currency across living and eliminated phases, unlock new Heroes, equip them during intermission, and continue progressing.

## 16. Monetization

Monetization focuses on progression, convenience, and cosmetics while avoiding aggressive pay-to-win advantages or breaking fair role rotation.

|Product|Function|Price Target|
|---|---|---|
|Captain America Unlock|Accessible first Hero|1,000 (~4–5 matches)|
|Spider-Man Unlock|Mid-tier mobility unlock|1,500|
|Hulk Unlock|Mid-high tank unlock|2,000|
|Thor Unlock|High-tier bruiser unlock|2,500|
|Iron Man Unlock|Flagship aerial + Hulkbuster unlock|3,000|
|2x Cash Pass|Doubles shared currency earnings|Premium pass|
|Doom Queue Boost|Increases Doom selection priority|Premium|
|Doom Queue Skip|Advances Doom selection queue|Premium|
|Hero Skins|Cosmetic Hero customization|Premium|
|Doom Skins|Armor and cloak variations|Premium|
|Finishers|Alternative cinematic execution animations|Premium|
|Battle Pass (Premium)|Premium reward track|799 Robux (~$9.99)|
|Battle Pass (Premium+)|Includes 10 tier skips + exclusive finisher|1,499 Robux (~$14.99)|

## 17. Controls and Mobile Accessibility

Mobile accessibility is a top priority, keeping the screen uncluttered across all roles.

- **Doom HUD**: Standard movement joystick, contextual Run/Flight control (hold run while grounded for Overdrive, tap to toggle Flight, jump input controls altitude), compact ability buttons, booster fuel gauge, and Overload meter.
    
- **Doombot HUD**: Reuses Doom's exact contextual Flight control plus three compact ability buttons (Small Beam, X-ray, Healing) so players immediately know the layout.
    
- **PC Controls**: Adapted keyboard and mouse bindings mirroring the same contextual flow.
    

---

## Part 5: Onboarding, Live-Ops, and Retention

## 18. FTUE — Doom-First Simulated Match

The first session is a **scripted, bot-filled simulated match** where the player is Doom. There is no lobby, no role selection, and no long explanation—just a compressed version of the real game that teaches through action.

**First 90 Seconds:**

|Time|What Happens|What the Player Learns|
|---|---|---|
|0:00–0:10|Player spawns as Doom in the Great Hall overlooking the courtyard. 3 AI "Survivors" run in below.|"I am Doom. They are the enemy."|
|0:10–0:25|A subtle on-screen prompt appears only when relevant: "Hold [Run] to Overdrive." Player sprints and smashes through a wall or statue.|Overdrive + voxel destruction feel|
|0:25–0:45|Bots scatter behind cover. Prompt: "Aim and hold [Laser]." Player carves through a wall and hits a bot.|Laser Beam + destruction|
|0:45–1:05|A bot hides behind a pillar. Prompt: "Press [Blast]." Energy Blast destroys the cover and knocks the bot back.|Energy Blast + area damage|
|1:05–1:30|A bot tries to flee. Prompt: "Press [Chains]." Chains pull the bot in, player finishes it with a punch.|Arcane Chains + melee finisher|

After this, the game **quietly transitions** into a normal-feeling match: the player keeps playing as Doom against a few more bots, earns their first currency, and the round ends with a victory screen showing "You defeated the Survivors" + currency earned.

**Guidance Philosophy: Contextual, Not Instructional**

- **Trigger-based prompts**: A control hint only appears the first time a situation calls for it (e.g., "Hold [Run]" only when the player is standing still with fuel available).
    
- **Auto-dismiss**: Prompts fade after 3 seconds or as soon as the player performs the action—no persistent HUD clutter.
    
- **No walls of text**: One short line, max 5–7 words, positioned near the relevant input (bottom-center for movement, near crosshair for abilities).
    
- **Silent failure is fine**: If the player ignores a prompt, nothing breaks—the bot AI just keeps acting naturally, and the prompt can reappear once later if still relevant.
    
- **No "Tutorial Complete" screen**: The simulated match flows directly into the real lobby/intermission with zero interruption.
    

**Bot AI for the Tutorial Match:**

- **3–4 AI Survivors** with simple but believable behavior: spread out, take cover, shoot at Doom, occasionally revive each other, and flee when low HP.
    
- **Scripted escalation**: Bots start passive (letting the player land the first Laser/Blast), then become more aggressive as the match progresses, so the player naturally learns defensive tools (Energy Shield, X-ray) in the second half.
    
- **No forced failure**: The player cannot lose this first match—it's a guaranteed win to build confidence, but the bots still fight back enough to make it feel earned.
    
- **Teach Shield + X-ray passively**: Around the 1:30 mark, one bot lands a few hits, and a subtle prompt appears: "Press [Shield]" or "Press [X-ray]" only if the player hasn't discovered them yet.
    

**Transition to Real Matches:**

- **Round 1**: Guaranteed Doom (the tutorial bot-match itself).
    
- **Round 2 onward**: Normal role selection applies—player can queue as Doom (if priority allows) or pick Soldier/Hero.
    
- **No repeated tutorials**: This Doom-first simulation runs exactly once per account; returning players skip straight to the lobby.
    

## 19. Hero Trial Tickets

Players get **3 trial tickets per day**, letting them play any locked Hero for one full round without owning it.

|System|Design|
|---|---|
|Daily allotment|3 trial tickets, refreshed at daily reset (server midnight UTC)|
|Usage|1 ticket = 1 full round as any locked Hero of the player's choice|
|Hero selection|Player picks any Hero from the roster during intermission, even if locked|
|Currency earned|Trial rounds still earn full shared currency (same payout as a normal round)|
|No purchase pressure|Trial does not auto-convert to a purchase; player can buy the Hero later with earned currency|
|UI|Ticket counter shown in the Hero selection screen ("3 Trials Left Today")|

This solves a real friction point: new players often can't afford a 1,000–3,000 currency Hero unlock early on, so trials let them experience the full Hero kit (all 6 abilities) before deciding to grind or pay.

## 20. New Player Queue Priority

New players (first 3 rounds or first session) get boosted priority in **both** the Doom queue and the Hero queue, so they experience the core fantasy and Hero gameplay early rather than being stuck as a background Soldier.

|Queue|New Player Priority|Duration|Purpose|
|---|---|---|---|
|Doom queue|2x normal priority weight|First 3 rounds|Guarantees they feel the power fantasy early|
|Hero queue|2x normal priority weight|First 3 rounds|Lets them try a Hero kit without grinding|
|Soldier queue|Normal|—|Default fallback|

**How it works in practice**: The Doom selection system already uses a priority/chance model (like _Murder Mystery 2_). New players get their priority weight doubled for their first 3 rounds, meaning they're roughly 2x more likely to be picked as Doom early on. Same logic applies to the Hero slot selection—new players are 2x more likely to get a Hero slot if they want one.

**Graceful decay**: After round 3, priority smoothly returns to normal (not a hard cutoff), so there's no jarring "you lost your boost" moment. The decay happens over rounds 4–6, tapering the 2x multiplier down to 1x.

**Integration with the Doom-First Tutorial**: Since new players already start as Doom in the bot-simulated match, the 2x Doom queue priority for rounds 1–3 reinforces that they keep getting Doom (or near-Doom) experiences in real matches too, rather than being thrown into Soldier-only rounds immediately after the tutorial.

- **Round 1**: Guaranteed Doom (the tutorial bot-match itself).
    
- **Rounds 2–3**: 2x Doom queue priority in real matches, so they likely get Doom again or at least a Hero slot.
    
- **Rounds 4–6**: Priority tapers back to normal.
    

This creates a smooth "power fantasy ramp"—new players feel like a boss for their first few sessions, then gradually experience the full role variety (Soldier, Hero, Doombot) as the priority boost fades.

## 21. Daily Quest System

Daily quests give players a reason to return every day, directly feeding D7/D30 retention while generating currency that feeds the Hero unlock loop.

|Quest|Reward|Reset|
|---|---|---|
|Play 3 rounds|150 currency|Daily|
|Deal 5,000 damage to Doom|200 currency|Daily|
|Revive 2 teammates|150 currency|Daily|
|Play as a Doombot for 1 round|100 currency|Daily|
|Win 1 round as Survivor|250 currency|Daily|
|Survive 1 round as Doom|300 currency|Daily|

**Streak bonus**: Completing all daily quests 3 days in a row grants a 1.5x currency multiplier for that day's quest rewards, encouraging consecutive logins without being punishing (streak resets gracefully rather than wiping all progress).

## 22. Battle Pass System

A seasonal battle pass (30–40 tiers, ~6-week season) creates a recurring revenue stream and gives players a long-term progression goal beyond individual Hero unlocks.

**Free Track vs Premium Track:**

|Tier|Free Track Reward|Premium Track Reward (Robux)|
|---|---|---|
|1|200 currency|500 currency + Hero skin shard|
|5|Bandage skin|Exclusive Doom cloak color|
|10|500 currency|1,000 currency|
|15|Emote|Hero skin (limited)|
|20|750 currency|1,500 currency|
|25|Doom skin shard|Exclusive finisher animation|
|30|1,000 currency|2,000 currency + exclusive Hero skin|
|35|Emote|Doom skin (limited)|
|40|1,500 currency|3,000 currency + prestige badge|

**Premium pass price**: 799 Robux (~$9.99), with a "Premium+" tier at 1,499 Robux that includes 10 instant tier skips and an exclusive animated finisher.

**Battle Pass Progression:**

- **XP Sources**: Damage dealt (1 XP per 50 damage), eliminations (50 XP), revives (30 XP), Doombot actions (10 XP per action), round completion (100 XP), daily quest completion (200 XP bonus).
    
- **Tier Requirement**: ~500 XP per tier early, scaling to ~1,000 XP per tier late, so a casual player (2–3 rounds/day) finishes the pass in ~5–6 weeks.
    
- **Catch-up mechanic**: Players who join mid-season can purchase tier skips with Robux, and unclaimed rewards roll over for 7 days after season end.
    

---

## Part 6: Technical Architecture

## 23. Module-First Luau Architecture

All game logic lives in `ModuleScript`s required by a single server bootstrapper (`MainServer.lua`) and a single client bootstrapper (`MainClient.lua`), rather than scattering dozens of standalone Scripts across the game. Modules run once and cache their returned table, so repeated `require()` calls are nearly free.
## 24. QuickNet Networking Layer

QuickNet serves as the **only** client-server communication layer, replacing RemoteEvents/RemoteFunctions entirely with a thin abstraction wrapper.

- **Net Wrapper**: A `NetWrapper.lua` module abstracts QuickNet calls (e.g., `Net.fire("CastAbility", playerId, abilityId)`), so swapping networking libraries later only changes one file.
    
- **Channel Organization**: Group QuickNet channels by domain (`Combat`, `Doom`, `Hero`, `Doombot`, `Economy`, `Voxel`, `Tutorial`) rather than one giant channel, keeping payloads small and rate-limitable per domain.
    
- **Payload Validation**: Every incoming payload is type-checked and range-checked server-side before being trusted, regardless of QuickNet's speed.
    

## 25. Frame-Safe Game Loop (dt)

Every time-based value—movement, fuel drain, bleed timers, cooldowns, Overload energy gain, ragdoll duration—must be scaled by `dt` so the game runs identically at 30, 60, or 144 FPS.

- **Server Heartbeat**: Use `RunService.Heartbeat:Connect(function(dt) ... end)` on the server for all authoritative simulation (fuel regen, bleed ticks, cooldowns, Overload accumulation).
    
- **Client RenderStepped**: Use `RunService.RenderStepped:Connect(function(dt) ... end)` on the client for visual-only updates (camera shake via Shake, UI bars, debris animation) so visuals stay smooth without affecting server truth.
    
- **Fixed Timestep for Physics**: For voxel destruction physics and ragdoll, use a fixed timestep accumulator (step at 1/60s) to keep physics deterministic across frame rates.
    
- **No Per-Frame Allocations**: Avoid creating tables, closures, or new instances inside the per-frame loop—preallocate and reuse to minimize garbage collection pressure.
    

## 26. Anti-Cheat Architecture

The core principle is **never trust the client**—every action that changes shared game state must be validated server-side against authoritative game state, with rate limits and sanity checks.

|Threat|Server-Side Validation|Enforcement|
|---|---|---|
|Speed/Fly hacks|Compare client-reported position delta against max legal speed × dt, accounting for abilities (dash, flight, slide)|Rubberband correction, suspicion score|
|Damage spoofing|Server calculates all damage from its own state; client only sends intent (e.g., "I fired")|Reject invalid damage claims outright|
|Cooldown bypass|Store cooldown end-times on the server using `os.clock()`, reject casts before cooldown expires|Reject cast, flag repeat offenders|
|Currency spoofing|All currency math happens server-side; client never sends currency values|Atomic transactions, audit log|
|Ammo/resource spoofing|Server tracks magazine count, fuel, medkit uses—client sends "reload" or "use" intent only|Reject invalid resource claims|
|Teleport/position hacking|Sample positions server-side at intervals, flag statistical outliers (with ping-adjusted tolerance)|Rubberband, suspicion score, kick on threshold|
|Spam/flooding|Per-player, per-channel token bucket rate limiter (max legal rate + jitter buffer)|Reject excess calls, flag repeat offenders|

**Anti-Cheat Design Principles:**

- **Suspicion Scoring**: Rather than instant-kicking on one suspicious event, accumulate a suspicion score over time with decay, since lag and legitimate ability spikes (dash, knockback, Gamma Leap) can look like cheating.
    
- **Ping Adjustment**: Scale all movement/speed tolerances by the player's ping so high-latency players aren't falsely flagged.
    
- **Silent Rejection**: For most violations, silently reject the action (don't rubberband or kick immediately) to avoid tipping off exploiters about exactly what triggered detection.
    

## 27. Library Integration

- **Trove** for Cleanup: Used in every Service/Controller to manage connections, instances, and timers so nothing leaks when a round ends or a player leaves.
    
- **Shake** for Feedback: Client-side only—Shake handles camera shake for executions, Energy Blast impacts, and voxel destruction without touching server state.
    
- **QuickNet** for All Communication: Every client intent (cast, move, heal, convert) flows through `NetWrapper` → `AntiCheatService.validate()` → relevant `Service`, keeping the validation gate centralized.
    

## 28. Module Dependency Rules

To avoid circular requires and keep load times fast, enforce a strict one-directional dependency flow:

- `Config` modules have **zero** dependencies (pure data tables).
    
- `Shared` modules may only require `Config` modules.
    
- Server `Services` may require `Shared` and `Config` modules, plus other Services only through a central `ServiceRegistry` (not direct cross-requires).
    
- Client `Controllers` may require `Shared` and `Config` modules, plus listen to QuickNet channels.
    
- Never require a module inside a per-frame loop or hot path—require once at init and cache the reference.
    

---

## Part 7: Roadmap and Open Decisions

## 29. Outstanding Design Decisions

|Category|Remaining Decisions|
|---|---|
|Combat|Fine-tuning Doom's damage values and stagger mechanics based on playtests|
|Heroes|Exact ability cooldowns, durations, and cross-role balancing tweaks|
|Soldiers|Final rifle stats, explosive damage, and exact bleed/injury timers|
|Maps|Second map concept (destructible city block) and destruction boundaries|
|Economy|Final currency payouts and Hero price adjustments based on retention data|
|Doom|Fuel capacity, drain rates, and grounded regeneration speed fine-tuning|
|Abilities|Exact cooldowns, durations, and damage for Doom and Doombots|
|Overload|Energy gain rates and active duration fine-tuning|
|Robots|Conversion timer, active cap, Healing target rules, and AI fallback tuning|
|Matches|Server size, round duration, and respawn rules finalization|
|Monetization|Robux pricing and Doom priority caps|
|Technical|Voxel destruction replication and mobile frame-rate benchmarks|
|FTUE|Exact bot AI behavior tree and contextual prompt trigger conditions|
|Live-Ops|Battle pass season length, quest rotation, and reward pacing|

## 30. Development Priorities

1. **Phase 1 — Core Combat**: Doom vs. Tactical Soldiers, Assault Rifle, Tactical Slide, Doom melee, basic abilities, and health/damage systems.
    
2. **Phase 2 — Doom's Identity**: Booster fuel, Overdrive, Flight, real-time voxel destruction prototype and mobile benchmark, Laser Beam, Energy Blast, Energy Shield, and Arcane Chains.
    
3. **Phase 3 — Medical and Conversion Systems**: Downed/revive states, tiered auto-stopping blood loss, limb injuries, automatic Doombot conversion, the four-ability Doombot kit, AI fallback, and mid-round joining.
    
4. **Phase 4 — Hero System**: Hero selection, distinct Hero abilities, dynamic Hero cap scaling, and cross-role balancing.
    
5. **Phase 5 — Onboarding and Live-Ops**: Doom-first FTUE tutorial, trial tickets, queue priority, daily quests, and battle pass.
    
6. **Phase 6 — Progression**: Shared currency, role-specific payouts (including Doombot rewards), Hero unlocks, Doom selection priority, and lobby/intermission loops.
    
7. **Phase 7 — Polish and Release**: Voxel optimization pass, mobile HUD tuning, animations, executions, sound design, monetization, and playtesting.
    

## 31. Overall Vision

_DOOMSDAY PROTOCOL_ aims to be a chaotic, destructive, and deeply replayable asymmetrical Roblox boss fighter where every player contributes from start to finish—whether fighting as a Hero, surviving injuries as a Soldier, disrupting heals as a Doombot, or tearing the map apart as Doom. Its three highest priorities are fun and satisfying combat, meaningful teamwork and counterplay, and real-time voxel destruction that genuinely transforms the battlefield.