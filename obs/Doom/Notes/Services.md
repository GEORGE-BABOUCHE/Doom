# Services (current)
- `ServerScriptService/loader.server.luau` calls `ServiceLoader.load(Services)`: every module in `Services/` is required automatically; optional `Init()`, `Start()`, `Tick(dt)` (one shared Heartbeat). Errors are pcall'd and warned. Add a service = drop a folder with `init.luau`.
- **Use instance-path requires** (`require(script.Parent.X)`, `require(ReplicatedStorage...)`), never string paths across services.
- Services: `CombatService` (health, see [[Combat]]), `SoldierService` (rifle/slide/grenade), `DoomService` (Doom kit), `RoundService` (+`Phases`), `VoxelService`, `AntiCheatService`, `BotService` (solo-test AI soldiers + dummy Doom), `AdminService` (Studio only), `DoombotService` (old wave bots, OFF).
- Client: `Client/Loader.luau` starts CombatController, DoomController, CombatFx, Feel, TouchControls, VoxelRenderer, RoundController, Hud, AdminPanel, then TimerHandler (last, it waits for GamePlayGui). Keys: `Inputs.luau`. See [[Inputs]].
