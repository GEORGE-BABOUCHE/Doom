# Step 6 — Economy
Back to [[00-MASTER-PLAN]] · Prev: [[05-STEP-round-flow]] · Next: [[07-STEP-polish]]

**Status:** Superseded by Phase P6 in [[00-MASTER-PLAN]] (not started; content below still valid).

## Goal
Server-side Doom Coins, XP, rewards, hero/boss progression and cosmetics, with safe persistence. Robux for cosmetics only.

## Task Breakdown
1. **Data schema** — extend `DataServiceTyped` (ProfileStore) template: `coins, heroLevel, heroXp, bossLevel, bossXp, unlockedClasses, unlockedAbilities, ownedCosmetics, equippedCosmetics, schemaVersion`. Add migration stub.
2. **EconomyService** — `award(player, amount, reason)`, `spend(player, amount, reason) → bool`, atomic, server-only; every transaction logged (reason, round id) for audit.
3. **RewardCalculator (pure)** — inputs: round stats (damage dealt, kills, bot kills, survival time, objectives, win/loss, role) → coins + XP. Weights in `Config/Economy.luau`; caps per round to blunt farming/exploits.
4. **Event sources** — subscribe to `CombatService.Died`, `DoombotKilled`, `RoundEnded`, `CoreDestroyed`; accumulate per-player stats during round, pay out once in Rewards phase (idempotent per round id).
5. **Eliminated-player participation** — pay bot-kill coins to eliminated players per GDD §2.1 (depends on open design decision from [[04-STEP-doombot-ai]]).
6. **ProgressionService** — XP → level curve (config); level-gated unlocks for Hero weapons/abilities and Doom Lord abilities; `canUse(player, itemId)` consumed by Hero/Role/Doom services.
7. **Cosmetics shop** — catalog config; purchase with coins and/or Robux (`MarketplaceService.ProcessReceipt` with idempotent handling + DataStore write confirmation before granting). Cosmetic-only: assert no gameplay stat in catalog schema.
8. **Client sync** — `Economy.Balance`, `Economy.RewardSummary` server→client; `Economy.Purchase {itemId}` client→server request (validated). Minimal UI hooks; real UI in Step 7.
9. **Persistence safety** — session lock via ProfileStore, autosave interval, `BindToClose`, release on leave; never trust a cached client balance.
10. **Tests** — RewardCalculator, level curve, spend atomicity (no negative balance, no double-spend under rapid requests).

## Files / Modules
```
Services/EconomyService/{init,RewardCalculator,Shop,Receipts}.luau
Services/EconomyService/ProgressionService.luau
Modules/Shared/Config/{Economy,Cosmetics,Progression}.luau
DataServiceTyped template/schema (extend)
Modules/Client/EconomyController.luau
NetWorking/NetWorkEvents.luau   (Economy.Balance, Economy.RewardSummary, Economy.Purchase)
tests/Economy/*.spec.luau
```

## Architecture Notes
- **Server-authoritative:** balances live in profile data server-side; the client only displays.
- **QuickNet:** `Economy.Purchase` carries itemId only; price/ownership resolved server-side.
- **dt:** survival-time rewards computed from phase timestamps/accumulated dt, not client reports.
- **Anti-cheat:** per-round payout caps, idempotent round ids, purchase rate limit, spend validated against server balance, receipt handler returns `NotProcessedYet` on any save failure.

## Acceptance Criteria
- [ ] Coins/XP change only via server code paths; no client path can award.
- [ ] Rewards paid exactly once per player per round (re-entry/duplicate events don't double-pay).
- [ ] Rapid duplicate purchase requests cannot overspend or double-grant.
- [ ] Data survives rejoin and server shutdown (`BindToClose` tested).
- [ ] Level-ups unlock gated items and `canUse` enforces them in Hero/Doom services.
- [ ] Cosmetic catalog has no gameplay-affecting fields; Robux purchases are idempotent.
