local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EnumList = require(ReplicatedStorage.Packages.EnumList)

return {
    movementStates = EnumList.new("MovementStates",{"Idling","Walking","Running","Crouching"})
}
