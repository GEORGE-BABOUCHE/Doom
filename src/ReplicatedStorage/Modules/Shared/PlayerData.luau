--!strict
-- Saved player data (DataServiceTyped = ProfileStore + replication). Require it from ONE server module (EconomyService) and, on the
-- client, only inside task.spawn: the client side blocks until the player's data has arrived.
-- Studio uses a mock store (never touches real saves). Bump profileStoreIndex only for a breaking change: new keys reconcile on join.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataServiceTyped = require(ReplicatedStorage.Packages.DataServiceTyped)

export type Data = {
	Cash: number,
	DoomPriority: number, -- grows each round you are not Doom, 0 when you are (DoomQueue)
	OwnedHeroes: { [string]: boolean }, -- bought with Cash (Config.Heroes[id].Unlock)
	Stats: { Rounds: number, Wins: number, DoomRounds: number, Kills: number, Revives: number, DamageToDoom: number },
	-- reset when Day (UTC day number) changes: trial tickets left, quest progress by Config quest Id; Streak = days in a row with every quest done
	Daily: { Day: number, Trials: number, Progress: { [string]: number }, Streak: number, StreakDay: number },
	TutorialDone: boolean, -- GDD 18 first match finished (accounts that already played a round count as done)
}

local template: Data = {
	Cash = 0,
	DoomPriority = 0,
	OwnedHeroes = {},
	Stats = { Rounds = 0, Wins = 0, DoomRounds = 0, Kills = 0, Revives = 0, DamageToDoom = 0 },
	Daily = { Day = 0, Trials = 0, Progress = {}, Streak = 0, StreakDay = 0 },
	TutorialDone = false,
}

return DataServiceTyped({ template = template, profileStoreIndex = "PlayerData_v1", useMock = RunService:IsStudio() })
