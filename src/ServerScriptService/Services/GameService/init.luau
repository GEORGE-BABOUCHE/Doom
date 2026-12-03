local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EasyTimer = require(ReplicatedStorage.Packages.EasyTimer)
local Replica = require(ReplicatedStorage.Packages.Replica).Server
local signal = require(ReplicatedStorage.Packages.signal)
local Configuration = require(script.Configuration)
local GameModesFolder = script.GameModes

local States = {
    start = "starting",
    Intermission = "Inter",
    playing = "play",
    ending = "end"
}
local GameModes = {
    Survival = require(GameModesFolder.Survival)
}




local GameService = {}
export type GameService = typeof(GameService)
GameService.players = {} ::{Player?}
GameService.state = States.start
GameService.signals = {
    Left = signal.new(),
    Eliminated = signal.new(),
}
GameService.globalReplica = Replica.New({
    Token = Replica.Token("GameServiceData"),
    Data = {
        startTime = 0,
        timerDuration = 0,
        state = States.start
    }
})

function GameService.start(self: GameService)
    self.state = States.start
    self:updateState()
    repeat
        task.wait(0.5)
        warn("Not enough players to start. Current :",#self.players,"/",Configuration.MinimumPlayers)
    until #self.players >= Configuration.MinimumPlayers
   self:Intermission()
end

function GameService.Intermission(self: GameService)
    self.state = States.Intermission
    self:updateState()
    self:updateTimer(Configuration.IntermissionTime)
    local timer = EasyTimer.new("Intermission",Configuration.IntermissionTime+2)
    timer.ended:Wait()
    self:Play()
end

function GameService.Play(self: GameService)
    self.state = States.playing
    self:updateState()
    GameModes.Survival.Play(self)
    self:End()
end

function GameService.End(self: GameService)
    self.state = States.ending
    self:updateState()
    self:updateTimer(Configuration.ConclusionTime)
    EasyTimer.new("Ending",Configuration.ConclusionTime+2).ended:Wait()
    self:start()
end

function GameService.updateState(self: GameService)
    self.globalReplica:Set({"state"},self.state)
end

function GameService.updateTimer(self: GameService, t: number)
    self.globalReplica:Set({"timerDuration"},t)
    self.globalReplica:Set({"startTime"},os.time())
end

Players.PlayerAdded:Connect(function(player: Player)
    if not table.find(GameService.players, player) then table.insert(GameService.players,player) end
end)

Players.PlayerRemoving:Connect(function(player: Player)
    if table.find(GameService.players, player) then
        table.insert(GameService.players,player)
        GameService.signals.Left:Fire(player)
    end
end)
GameService.globalReplica:Replicate()
return GameService
