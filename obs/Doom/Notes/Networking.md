# Networking (QuickNet)
- Declare events in `ReplicatedStorage/NetWorking/NetWorkEvents.luau`: `Events.X.Name = QuickNet:register("Name", data.String, ...):SetRateLimit(max, seconds)` (zero-arg events work: `register("Reload")`). Default 60/s per player per event (this IS the rate limiter).
- Server `Event.OnServerEvent:Connect(function(player, ...))`; client `Event:FireServer(...)`; server->client `FireClient(s)/FireAllClients`, client `OnClientEvent`.
- Current events: Combat.Fire/Reload/Slide/SlideStop/Throw; Doom.UseAbility(id, aim)/Aim/Punch/Move(mode); Round.Result; Debug.Admin/Blast (Studio only).
- Most state reaches clients as **replicated attributes** instead of events (Hp, Shield, Bleed, Ammo, Mode, Fuel, Cd*, Rooted, ChainHp, HitSeq, BlastSeq, Phase, Role). Client-set attributes do NOT replicate back.
