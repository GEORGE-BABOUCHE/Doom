local GuiService = game:GetService("GuiService")
local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local Helper = {}

function Helper.scaleCalculate(absolute: Vector2, inset: boolean?): UDim2
    local viewportSize = workspace.CurrentCamera.ViewportSize
    local offset = inset and GuiService:GetGuiInset() or Vector2.zero

    return UDim2.fromScale((absolute.X - offset.X) / viewportSize.X, (absolute.Y - offset.Y) / viewportSize.Y)
end

function Helper.absoluteToScale(object: GuiObject, anchorPosition: Vector2): UDim2
    if not object or not object.Parent then
        return UDim2.new()
    end

    local parent = object.Parent
    anchorPosition -= GuiService:GetGuiInset()

    if parent.AbsoluteSize.X > 0 and parent.AbsoluteSize.Y > 0 then
        local relativePosition = anchorPosition - parent.AbsolutePosition

        return UDim2.fromScale(relativePosition.X / parent.AbsoluteSize.X, relativePosition.Y / parent.AbsoluteSize.Y)
    end

    return Helper.scaleCalculate(anchorPosition)
end

function Helper.calculateDelta(currentPosition: Vector2, lastPosition: Vector2)
    if not currentPosition or not lastPosition then
        return Vector2.zero
    end
    return Vector2.new(currentPosition.X - lastPosition.X, currentPosition.Y - lastPosition.Y)
end


function Helper.findFirstObject(position: Vector2): GuiObject?
    local inset = GuiService:GetGuiInset()
    local adjustedPosition = position - inset

    local object = PlayerGui:GetGuiObjectsAtPosition(adjustedPosition.X, adjustedPosition.Y)[1]
    return object
end

return Helper
