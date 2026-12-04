# AntiCheat
- `AntiCheatService`: pure validators `validVector/validDirection/withinRange`. Used by Fire/Throw (origin within `Combat.MaxOriginDrift` of the server position, unit direction) and Doom abilities.
- Server-side already: cooldowns on `os.clock`, ammo/charges/fuel, Laser turn rate, team rules, phase/role checks, QuickNet per-event rate limits.
- Missing vs GDD 26: suspicion score with decay, ping-adjusted speed/teleport sampling, silent rejection, audit log. Not yet tested over a real network (spoof matrix).
