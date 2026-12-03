local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Main = script.Parent.Parent
local Helper = require(Main.Helper)

local Types = require("../Types")
type DragContext = Types.DragContext

function onDragStart(context: DragContext)
    context.dragObject = context.object
    if context.dragObject then
        context.dragObject.Position = Helper.absoluteToScale(context.dragObject, context.position)
    end
end

function onDragMove(context: DragContext)
    if context.dragObject then
        context.dragObject.Position = Helper.absoluteToScale(context.dragObject, context.position)
    end
end

function onDragEnd(context: DragContext)
    if context.dragObject then
        context.dragObject.Position = Helper.absoluteToScale(context.dragObject, context.position)
    end
end

return {
    tag = "Drag",
    onDragStart = onDragStart,
    onDragEnd = onDragEnd,
    onDragMove = onDragMove,
}
