--!strict
-- The game uses R6 (the root is the torso centre and the legs are 2 studs long, HipHeight 0). Height of the root above the floor when
-- standing: 3 on R6 (and ~3.1 on R15, kept so a stray R15 rig does not break the height maths).
local Rig = {}

function Rig.standHeight(hum: Humanoid, root: BasePart): number
	return hum.HipHeight + root.Size.Y / 2 + (if hum.RigType == Enum.HumanoidRigType.R6 then 2 else 0)
end

return Rig
