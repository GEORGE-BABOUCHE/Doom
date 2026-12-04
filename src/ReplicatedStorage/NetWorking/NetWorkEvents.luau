local QuickNet = require("./QuickNet")

local data = QuickNet.Data

local Events = {
    Combat = {},
    Round = {},
    Doom = {},
    Debug = {},
}

-- Soldier (client sends intent only; the server owns ammo, cooldowns and damage)
Events.Combat.Fire = QuickNet:register("Fire", data.String, data.Vector3F32, data.Vector3F32):SetRateLimit(30, 1) -- weapon, origin, direction
Events.Combat.Reload = QuickNet:register("Reload"):SetRateLimit(5, 1)
Events.Combat.Slide = QuickNet:register("Slide"):SetRateLimit(5, 1)
Events.Combat.SlideStop = QuickNet:register("SlideStop"):SetRateLimit(5, 1)
Events.Combat.Throw = QuickNet:register("Throw", data.Vector3F32, data.Vector3F32):SetRateLimit(5, 1) -- origin, direction

-- Doom
Events.Doom.UseAbility = QuickNet:register("UseAbility", data.String, data.Vector3F32):SetRateLimit(10, 1) -- ability id, aim direction (unit)
Events.Doom.Aim = QuickNet:register("DoomAim", data.Vector3F32):SetRateLimit(40, 1) -- current aim while holding Laser
Events.Doom.Move = QuickNet:register("DoomMove", data.String):SetRateLimit(10, 1) -- "Walk" | "Overdrive" | "Flight"
Events.Doom.Punch = QuickNet:register("Punch", data.Vector3F32):SetRateLimit(6, 1)

Events.Round.Result = QuickNet:register("RoundResult", data.String)

-- Studio-only (AdminService / VoxelService ignore them in live servers)
Events.Debug.Admin = QuickNet:register("Admin", data.String, data.String):SetRateLimit(20, 1)
Events.Debug.Blast = QuickNet:register("Blast", data.Vector3F32):SetRateLimit(5, 1)
Events.Debug.Ping = QuickNet:register("Ping", data.NumberU16)
Events.Debug.Pong = QuickNet:register("Pong", data.NumberU16)

return Events
