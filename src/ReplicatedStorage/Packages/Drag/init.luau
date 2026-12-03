--//SERVICES\\--
----------------

local CollectionService = game:GetService("CollectionService")

--//MODULES\\--
---------------

local Trove = require("./trove")
local Helper = require(script.Helper)
local Types = require(script.Types)

type DragBehavior = Types.DragBehavior
type DragContext = Types.DragContext
type DragManager = Types.DragManager
type DragType = Types.DragType

local function getCleanContext(object: GuiObject, dragDetector: UIDragDetector): DragContext
    return {
        object = object,
        detector = dragDetector,

        position = nil,
        lastPosition = nil,
        delta = Vector2.zero,
        moveId = 0,

        AnchorAbsolute = object.AbsolutePosition + object.AbsoluteSize * object.AnchorPoint,

        clickOffset = Vector2.zero,
        dragging = false,
        dragObject = nil,
    }
end

local function registerObject(object: GuiObject, behavior: DragBehavior)
    local dragDetector = object:FindFirstChildOfClass("UIDragDetector")
    local trove = Trove.new()
    if not dragDetector then
        dragDetector = Instance.new("UIDragDetector")
        dragDetector.ActivatedCursorIcon = behavior.ActivatedIcon or ""
        dragDetector.CursorIcon = behavior.HoverIcon or ""
        dragDetector.Parent = object
    end

    local context = getCleanContext(object, dragDetector)
    dragDetector.DragStyle = Enum.UIDragDetectorDragStyle.Scriptable

    trove:Connect(dragDetector.DragStart, function(inputPosition)
        context.position = inputPosition
        context.lastPosition = inputPosition
        context.dragging = true
        context.clickOffset = context.position - context.AnchorAbsolute
        behavior.onDragStart(context)
    end)

    trove:Connect(dragDetector.DragContinue, function(inputPosition)
        if not context.dragging then
            return
        end

        context.position = inputPosition
        context.delta = Helper.calculateDelta(inputPosition, context.lastPosition)

        if context.delta.Magnitude ~= 0 then
            context.moveId += 1
            behavior.onDragMove(context)
        end
        context.lastPosition = inputPosition
    end)

    trove:Connect(dragDetector.DragEnd, function(inputPosition)
        context.position = inputPosition
        if context.dragging then
            behavior.onDragEnd(context)
        end
        context.dragging = false
        context.dragObject = false

        context = getCleanContext(object, dragDetector)
    end)
    return trove
end

local Drag = {}
Drag.inited = false
Drag.Managers = {} :: { [string]: DragManager }
Drag.Behaviors = {} :: { [string]: DragBehavior }

function Drag.new(DragType: string): DragManager
    if Drag.Managers[DragType] then
        return Drag.Managers[DragType]
    end

    local self = {} :: DragManager
    self._trove = Trove.new()
    self.Registrations = {}
    self.tag = DragType
    self._behavior = Drag.Behaviors[DragType] or Drag.Behaviors.Default
    for _, object: GuiObject in CollectionService:GetTagged(self._behavior.tag) do
        if not self.Registrations[object] then
            self.Registrations[object] = registerObject(object, self._behavior)
        end
    end

    self._trove:Connect(
        CollectionService:GetInstanceAddedSignal(self._behavior.tag),
        function(object: GuiObject): ...any
            if not self.Registrations[object] then
                self.Registrations[object] = registerObject(object, self._behavior)
            end
        end
    )

    self._trove:Connect(
        CollectionService:GetInstanceRemovedSignal(self._behavior.tag),
        function(object: GuiObject): ...any
            local trove = self.Registrations[object]
            if trove then
                trove:Destroy()
                self.Registrations[object] = nil
            end
        end
    )

    function self:Destroy()
        for _, trove in pairs(self.Registrations) do
            trove:Destroy()
        end
        table.clear(self.Registrations)
        self._trove:Destroy()
        Drag.Managers[DragType] = nil
    end

    Drag.Managers[DragType] = self
    return self
end

if not Drag.inited then
    require(script.DragUI)
    local BehaviorsFolder = script:WaitForChild("Behaviors")

    for _, module in BehaviorsFolder:GetChildren() do
        Drag.Behaviors[module.Name] = require(module)
    end
    Drag.inited = true
end

return Drag
