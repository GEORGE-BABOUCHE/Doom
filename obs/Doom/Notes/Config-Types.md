# Config / Types
- `Shared/Config.luau` holds EVERY tunable, with GDD numbers marked and placeholders commented: `Soldier` (Rifle, Slide, Explosive), `Doom` (Hp, Punch, Laser, Blast, Fuel, Overdrive, Flight, Shield, Chains, XRay, Overload), `Bleed` tiers, `Injury`, `Voxel`, `Round`, `Combat`, `Doombot` (old), `Feel` (client), `Bots` (solo-test AI), `Names` (display names; heroes will use codenames from here).
- Deviations from the GDD (all in [[Decisions]]): slide cooldown 2.0 s, Chains = stun, flight = double-tap jump, Doom HP 10000 placeholder.
- `Shared/Types.luau`: Role = "Soldier" | "Doom", RoundPhase, and legacy enums.
