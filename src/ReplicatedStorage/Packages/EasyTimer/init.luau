local RunService = game:GetService("RunService")
local signal = require(script.Parent.signal)
local trove = require(script.Parent.trove)
local EasyTimer = {}
EasyTimer.__index = EasyTimer
EasyTimer._trove = trove.new()
EasyTimer.timers = {}

export type timer = {
    lifeTime:   number,
    runTime:    number,
    ended:      typeof(signal.new()),
    step:       typeof(signal.new())
}

function EasyTimer.new(name: string,lifeTime: number)
    local self = {} ::timer
    self.lifeTime = lifeTime
    self.runTime = 0

    self.ended = signal.new()
    self.step = signal.new()
    EasyTimer.timers[name] = self
    return self
end

RunService.Heartbeat:Connect(function(dt: number)
    for name,timer :timer in EasyTimer.timers do
        timer.runTime += dt
        timer.step:Fire(timer.runTime,dt)
        if timer.runTime >= timer.lifeTime then
            timer.ended:Fire()
            EasyTimer.timers[name] = nil
            timer.step:DisconnectAll()
        end
    end
end)
return EasyTimer
