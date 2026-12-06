local QuickNet = require("./QuickNet")

local data = QuickNet.Data

local Events = {
    Combat = {},
    Round = {},
    Doom = {},
    Medical = {},
    Doombot = {},
    Hero = {},
    Debug = {},
    Shop = {},
}

-- Soldier (client sends intent only; the server owns ammo, cooldowns and damage)
Events.Combat.Fire = QuickNet:register("Fire", data.String, data.Vector3F32, data.Vector3F32):SetRateLimit(30, 1) -- weapon, origin, direction
Events.Combat.Reload = QuickNet:register("Reload"):SetRateLimit(5, 1)
Events.Combat.Slide = QuickNet:register("Slide"):SetRateLimit(5, 1)
Events.Combat.SlideStop = QuickNet:register("SlideStop"):SetRateLimit(5, 1)
Events.Combat.Sprint = QuickNet:register("Sprint", data.Boolean):SetRateLimit(10, 1) -- hold to sprint (server sets the speed)
Events.Combat.Throw = QuickNet:register("Throw", data.Vector3F32, data.Vector3F32):SetRateLimit(5, 1) -- origin, direction

-- Doom
Events.Doom.UseAbility = QuickNet:register("UseAbility", data.String, data.Vector3F32):SetRateLimit(10, 1) -- ability id, aim direction (unit)
Events.Doom.Aim = QuickNet:register("DoomAim", data.Vector3F32):SetRateLimit(40, 1) -- current aim while holding Laser
Events.Doom.Move = QuickNet:register("DoomMove", data.String):SetRateLimit(10, 1) -- "Walk" | "Overdrive" | "Flight"
Events.Doom.Punch = QuickNet:register("Punch", data.Vector3F32):SetRateLimit(6, 1)

-- Medical (hold = start the channel, release = cancel; the server validates range, time and interruptions)
Events.Medical.Use = QuickNet:register("MedicalUse", data.String, data.Boolean):SetRateLimit(10, 1) -- "Revive" | "Medkit" | "Bandage", hold

-- Doombot kit (player-controlled robots): "Shoot" | "Dash" | "XRay" | "Heal" | "HealStop" + aim direction
Events.Doombot.Use = QuickNet:register("BotUse", data.String, data.Vector3F32):SetRateLimit(20, 1)

-- Heroes: pick during Prep ("" clears), and ability use: slot "1"-"4"/"U", aim direction, hold (true = press/hold, false = release)
Events.Hero.Pick = QuickNet:register("HeroPick", data.String):SetRateLimit(5, 1)
Events.Hero.Use = QuickNet:register("HeroUse", data.String, data.Vector3F32, data.Boolean):SetRateLimit(15, 1)
Events.Hero.Aim = QuickNet:register("HeroAim", data.Vector3F32):SetRateLimit(30, 1) -- current aim while a hold ability (blasters, laser) is held

Events.Round.Result = QuickNet:register("RoundResult", data.String)
Events.Round.Feed = QuickNet:register("Feed", data.String, data.String, data.String, data.String) -- kill feed: killer, killer team, victim, victim team

-- Shop (lobby): buy a hero with Cash; the server checks the price, ownership and balance
Events.Shop.BuyHero = QuickNet:register("BuyHero", data.String):SetRateLimit(5, 1)

-- Studio-only (AdminService / VoxelService ignore them in live servers)
Events.Debug.Admin = QuickNet:register("Admin", data.String, data.String):SetRateLimit(20, 1)
Events.Debug.Blast = QuickNet:register("Blast", data.Vector3F32):SetRateLimit(5, 1)
Events.Debug.Ping = QuickNet:register("Ping", data.NumberU16)
Events.Debug.Pong = QuickNet:register("Pong", data.NumberU16)

return Events
