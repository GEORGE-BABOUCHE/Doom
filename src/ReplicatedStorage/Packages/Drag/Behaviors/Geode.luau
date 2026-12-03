local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Main = script.Parent.Parent
local Helper = require(Main.Helper)
local DragUI = require(Main.DragUI)
local Types = require("../Types")
type DragContext = Types.DragContext

function onDragStart(context: DragContext)
	local ghost = context.object:Clone()
	local goal = Helper.scaleCalculate(context.position)
	ghost.Size = Helper.scaleCalculate(context.object.AbsoluteSize)
	ghost.Position = goal
	ghost.Parent = DragUI
	context.dragObject = ghost

	if context.dragObject then
		context.dragObject.Position = Helper.absoluteToScale(context.dragObject, context.position)
	end
end

function onDragMove(context: DragContext)
	if context.dragObject then
		local goalAbsolute = context.position
		local goal = Helper.absoluteToScale(context.dragObject, goalAbsolute)
		local rotationGoal = context.delta.X * 2
		local moveId = context.moveId

		while context.dragObject and context.moveId == moveId do
			local currentAnchor = context.dragObject.AbsolutePosition
				+ context.dragObject.AbsoluteSize * context.dragObject.AnchorPoint

			if (currentAnchor - goalAbsolute).Magnitude <= 0.1 then
				break
			end

			context.dragObject.Position = context.dragObject.Position:Lerp(goal, 0.1)
			context.dragObject.Rotation = (1 - 0.1) * context.dragObject.Rotation + 0.1 * rotationGoal
			task.wait()
		end

		if context.dragObject and context.moveId == moveId then
			context.dragObject.Position = goal
		end
	end
end

function onDragEnd(context: DragContext)
	if context.dragObject then
		local goal = Helper.absoluteToScale(context.dragObject, context.position)
		context.dragObject.Position = goal
		context.dragObject:Destroy()
	end
end

return {
	tag = "Geode",
	onDragStart = onDragStart,
	onDragEnd = onDragEnd,
	onDragMove = onDragMove,
}
