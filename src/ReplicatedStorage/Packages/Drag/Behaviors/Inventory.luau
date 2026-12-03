local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Main = script.Parent.Parent
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)
local Types = require("../Types")
local DragUI = require(Main.DragUI)
local Helper = require(Main.Helper)
local RadialProgress = require(Main.RadialProgress)

type DragContext = Types.DragContext
type Behavior = Types.DragBehavior

local function targetFound(context: DragContext, target: GuiBase)
	if not target or not target.Parent then
		return
	end

	if target:HasTag("hotbar") then
		if context.object.Parent:HasTag("hotbar") then
			return
		end
		NetWorkEvents.Inventory.PutInHotBar:FireServer(tonumber(context.object.Name), 99)
	elseif target:HasTag("inventory") then
		if context.object.Parent:HasTag("inventory") then
			return
		end
		NetWorkEvents.Inventory.PutInInventory:FireServer(tonumber(context.object.Name))
	else
		if target:HasTag("Item") then
			if context.object.Parent:HasTag("inventory") then
				if not target.Parent:HasTag("hotbar") then
					return
				end
				NetWorkEvents.Inventory.PutInHotBar:FireServer(tonumber(context.object.Name), tonumber(target.Name))
			elseif context.object.Parent:HasTag("hotbar") then
				if target.Parent:HasTag("hotbar") then
					NetWorkEvents.Inventory.SwapHotbar:FireServer(tonumber(context.object.Name), tonumber(target.Name))
				elseif target.Parent:HasTag("inventory") then
					NetWorkEvents.Inventory.PutInHotBar:FireServer(tonumber(target.Name), tonumber(context.object.Name))
				end
			end
		end
	end
end

local function getProgress(t, data)
	local percent = math.clamp(t / 0.25, 0, 1)
	local rotation = math.clamp(percent * 360, 0, 360)
	data.rotationR:set(math.clamp(rotation, 0, 180))

	if rotation > 180 then
		data.transparencyL:set(0)
	else
		data.transparencyL:set(1)
	end
	data.rotationL:set(math.clamp(rotation, 180, 360))
end

function onDragStart(context: DragContext)
	if context.object then
		local ui, data =
			RadialProgress(UDim2.new(0, context.object.AbsoluteSize.X / 1.5, 0, context.object.AbsoluteSize.Y / 1.5))
		local t = 0
		local startPos = context.position
		data.Position:set(Helper.scaleCalculate(startPos))
		while context.dragging and t < 0.25 and (context.position - startPos).Magnitude < 50 do
			t += task.wait()
			getProgress(t, data)
		end
		ui:destroy()
		if context.dragging and (context.position - startPos).Magnitude < 50 then
			local goal = Helper.scaleCalculate(startPos)
			local ghost = context.object:Clone()
			ghost.Size = Helper.scaleCalculate(context.object.AbsoluteSize)
			ghost.Position = goal
			ghost.Parent = DragUI
			context.dragObject = ghost
		else
			context.dragging = false
			context.dragObject = nil
		end
	end
end

function onDragMove(context: DragContext)
	if context.dragObject then
		local goalAbsolute = context.position
		local goal = Helper.absoluteToScale(context.dragObject, goalAbsolute)
		local moveId = context.moveId

		while context.dragObject and context.moveId == moveId do
			local currentAnchor = context.dragObject.AbsolutePosition
				+ context.dragObject.AbsoluteSize * context.dragObject.AnchorPoint

			if (currentAnchor - goalAbsolute).Magnitude <= 0.1 then
				break
			end

			context.dragObject.Position = context.dragObject.Position:Lerp(goal, 0.1)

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
		local target = Helper.findFirstObject(context.position)
		targetFound(context, target)
	end
end

return {
	tag = "Item",
	onDragStart = onDragStart,
	onDragEnd = onDragEnd,
	onDragMove = onDragMove,
	ActivatedIcon = 2300836754,
} :: Behavior
