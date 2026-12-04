# Step 2 — Combat System
Back to [[00-MASTER-PLAN]] · Prev: [[01-STEP-architecture]] · Next: [[03-STEP-voxel-destruction]]

**Status:** Complete (lean). Verified in Studio: real click -> Combat.Fire -> server raycast -> damage -> Hp attribute replicates; Died fires once and kills the Humanoid; bleed/effects/radial via server test. NOT verified: spoofed-fire rejection over the network (rapid-fire, wrong origin, non-unit dir), lag compensation (skipped), weapon ownership/phase/team checks (need Steps 5/6), WalkSpeed slow on a real hero. StateSync/Died net events replaced by Hp/MaxHp attributes. Specs: `tests/Combat/LimbHealth.spec.luau`.

## Goal
Server-authoritative locational damage: head/torso/limbs, blood loss, injury states, hit registration with anti-cheat.

## Task Breakdown
1. **Combatant registry** — `CombatService.register(model, kind, maxHp)` for Hero (100), Doombot (50), Boss (5000, scales with player count); unregister on death/leave.
2. **LimbHealth** — per-combatant state: 6 parts (Head, Torso, L/R Arm, L/R Leg), accumulated damage per part, `InjuryState` (Healthy → Injured → Crippled → Severed). Injured at 30 limb damage (config); Crippled/Severed thresholds in config.
3. **DamageResolver (pure function)** — `resolve(base, part, modifiers) → finalDamage` applying Head 2.0x / Torso 1.0x / Limb 0.8x. Pure → unit-testable.
4. **Blood loss** — damage-over-time on injured limbs, ticked via `Tick(dt)` (damage = rate × dt). Bandage/stop-bleed hook left for Hero abilities (Step 5).
5. **Injury effects** — crippled leg → WalkSpeed multiplier; crippled arm → weapon spread/slower swing; severed → visual + permanent for the round. Effects applied server-side, replicated via attributes/QuickNet.
6. **Hit registration** — client sends `{weaponId, origin, direction, clientTime}`; server re-casts (EasyCast / `workspace:Raycast`) from the *server-known* character position, with lag-compensation window (config, e.g. ≤150ms rewind of target positions using a ring buffer of recent positions).
7. **Weapon definitions** — data-driven `Weapons.luau` (damage, range, fire rate, type ranged/melee). One ranged + one melee placeholder.
8. **HitValidator** — checks: shooter alive & correct phase, weapon owned/equipped, fire-rate cooldown, origin within X studs of server position, range ≤ weapon range, line of sight, target alive, team-kill rules.
9. **Death handling** — signals `Died(victim, killer, part)` consumed by Round/Economy/Doombot; Heroes eliminated (no instant respawn in combat phase unless config says).
10. **Explosive/area damage API** — `CombatService.applyRadial(pos, radius, dmg, source)` for Voxel + boss abilities.
11. **Client `CombatController`** — input → fire intent, local cosmetic prediction only (muzzle flash, tracer); health/limb display driven by server state.
12. **Unit tests** — DamageResolver, LimbHealth transitions, rate limiting.

## Files / Modules
```
Services/CombatService/{init,LimbHealth,DamageResolver,HitValidator,BloodLoss,PositionHistory}.luau
Modules/Shared/Config/{Combat,Weapons}.luau
Modules/Shared/Types.luau                      (extend)
Modules/Client/CombatController.luau
NetWorking/NetWorkEvents.luau                  (Combat.Fire, Combat.StateSync, Combat.Died)
tests/Combat/*.spec.luau
```

## Architecture Notes
- **Server-authoritative:** client never sends damage numbers or hit part. Server derives part from the raycast hit instance name/attachment map.
- **QuickNet:** `Combat.Fire` (client→server, unreliable-safe? decide per QuickNet `Reliable` option), `Combat.StateSync` (server→client, delta only), `Combat.Died` (reliable).
- **dt:** blood loss and cooldowns use accumulated `dt`; fire-rate checks use `os.clock()` deltas server-side.
- **Anti-cheat:** rate limit on `Fire` (≤ weapon fireRate × 1.2 + burst), origin/direction sanity (unit-length, finite numbers, no NaN), reject if `|origin − serverPos| > tolerance`, log violation counts.

## Acceptance Criteria
- [ ] Unit tests prove 2.0x/1.0x/0.8x multipliers and 30-dmg limb threshold.
- [ ] Limb transitions Healthy→Injured→Crippled→Severed fire correct signals and effects.
- [ ] Blood loss ticks identically at 30 and 144 FPS (dt-safe test).
- [ ] Spoofed fires (rapid-fire, wrong origin, through walls, dead shooter, wrong phase) are rejected and counted.
- [ ] Legit shot hits registered under 100ms simulated latency via lag compensation.
- [ ] `Died` signal fires exactly once per death.
- [ ] No damage computed on the client.
