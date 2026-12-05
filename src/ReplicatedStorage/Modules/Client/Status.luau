--!strict
-- Speed multiplier from server-set status attributes (stagger, slow). WalkSpeed already carries them for walking; client-driven
-- movement (Doom's / Iron Man's flight) must apply it itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Modules.Shared.Config)

local Status = {}

function Status.speedMult(ch: Model): number
	local t = workspace:GetServerTimeNow()
	local m = 1
	if (ch:GetAttribute("StaggerUntil") :: number? or 0) > t then m *= Config.Hero.StaggerSpeedMult end
	if (ch:GetAttribute("SlowUntil") :: number? or 0) > t then m *= (ch:GetAttribute("SlowMult") :: number?) or 1 end
	return m
end

return Status
