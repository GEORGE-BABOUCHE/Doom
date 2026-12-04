# Technical rules (GDD 23-28)
- **Architecture:** logic in ModuleScripts required by ONE server bootstrapper (MainServer) and ONE client bootstrapper (MainClient). (Project today: `ServiceLoader` + `Client/Loader`; equivalent.)
- **QuickNet only.** `NetWrapper` module abstracts it (e.g. `Net.fire("CastAbility", ...)`). Channels by domain: Combat, Doom, Hero, Doombot, Economy, Voxel, Tutorial. Every payload type- and range-checked server-side. Flow: NetWrapper -> `AntiCheatService.validate()` -> Service.
- **dt everywhere:** movement, fuel, bleed, cooldowns, Overload, ragdoll. Server Heartbeat = authoritative sim; client RenderStepped = visuals only (camera shake via Shake, UI bars, debris). **Fixed 1/60 s timestep accumulator** for voxel/ragdoll physics. No per-frame allocations.
- **Libraries:** Trove in every Service/Controller for cleanup; Shake for client camera feedback; QuickNet for all comms.
- **Dependency rules:** Config = zero deps; Shared may require only Config; Services may require Shared+Config and other Services ONLY via a central `ServiceRegistry`; Controllers require Shared+Config; never `require` inside hot paths.
## Anti-cheat table (GDD 26)
| Threat | Validation | Response |
|---|---|---|
| speed/fly | client position delta vs max speed x dt, allowing dash/flight/slide | rubberband, suspicion score |
| damage spoof | server computes all damage; client sends intent | reject |
| cooldown bypass | cooldown end times server-side (`os.clock`) | reject, flag repeaters |
| currency spoof | server-only math, atomic transactions, audit log | - |
| ammo/resource spoof | server tracks mag, fuel, medkit uses; client sends reload/use intent | reject |
| teleport | sample positions at intervals, flag outliers (ping-adjusted) | rubberband, score, kick at threshold |
| spam | per-player per-channel token bucket | reject, flag |
Principles: suspicion SCORE with decay (not instant kicks), ping-adjusted tolerances, mostly SILENT rejection.
