local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Replica = require(ReplicatedStorage.Packages.Replica).Client

require(script.Parent.CombatController).Start()
require(script.Parent.DoomController).Start()
require(script.Parent.DoombotController).Start()
require(script.Parent.HeroController).Start()
require(script.Parent.ShiftLock).Start()
require(script.Parent.CombatFx).Start()
require(script.Parent.Vfx).Start()
require(script.Parent.ConvertFx).Start()
require(script.Parent.Feel).Start()
require(script.Parent.Sfx).Start()
require(script.Parent.CharacterAnim).Start()
require(script.Parent.TouchControls).Start()
require(script.Parent.VoxelRenderer).Start()
require(script.Parent.RoundController).Start()
require(script.Parent.Hud).Start()
require(script.Parent.AdminPanel).Start()
require(script.Parent.TutorialPrompts).Start()
Replica:RequestData()
-- Last: waits for GamePlayGui, which only exists after the server first spawns this player.
require(script.Parent.TimerHandler)
return true
