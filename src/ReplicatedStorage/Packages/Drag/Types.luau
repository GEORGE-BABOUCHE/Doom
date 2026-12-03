local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trove = require("../trove")

type TroveType = typeof(Trove.new())

export type DragType = "default" | "custom"

export type DragContext = {
    object: GuiObject,
    dragObject: GuiObject | nil,
    detector: UIDragDetector,

    position: Vector2,
    lastPosition: Vector2,
    delta: Vector2,
    moveId: number,

    AnchorAbsolute: Vector2,
    clickOffset: Vector2,
    dragging: boolean,
}

export type DragBehavior = {
    tag: string,
    onDragStart: (context: DragContext) -> (),
    onDragMove: (context: DragContext) -> (),
    onDragEnd: (context: DragContext) -> (),
    ActivatedIcon : number| string | nil,
    HoverIcon: number| string | nil,
}

export type DragManager = {
    _trove: TroveType,
    tag: string,
    Registrations: { [GuiObject]: TroveType },
    _behavior: DragBehavior,
    Destroy: () -> (),
}

return nil
