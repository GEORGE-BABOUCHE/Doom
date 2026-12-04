# Doombots (old wave bots are OFF)
`DoombotService` (wave spawner from the old v0.4 design) still exists but `RoundService` keeps it inactive (`setActive(false)`). The Complete GDD wants player-controlled Doombots from eliminated players (Phase 3): reuse its brain/pathing only for the AI fallback. Team attribute for them is `Bot`.
Solo-test opponents live in `BotService` (AI Soldiers + Dummy Doom), spawned from the admin panel only.
