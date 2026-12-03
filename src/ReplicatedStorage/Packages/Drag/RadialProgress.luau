local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DragUI = require(script.Parent.DragUI)

local fusion = require("../Fusion")
local Children = fusion.Children
local scoped = fusion.scoped

local function createUI(size: UDim2, scope, Position, rotationL, transparencyL, rotationR)
    return scope:New("CanvasGroup")({
        Name = "RadialProgressFrame",
        Position = Position,
        Size = size,
        BackgroundColor3 = Color3.fromRGB(34, 34, 34),
        Parent = DragUI,
        AnchorPoint = Vector2.new(0.5, 0.5),

        [Children] = {
            scope:New("UICorner")({
                CornerRadius = UDim.new(0.5, 0),
            }),
            scope:New("UIAspectRatioConstraint")({
                AspectRatio = 1,
                AspectType = Enum.AspectType.ScaleWithParentSize,
            }),
            scope:New("Frame")({
                Name = "Left",
                AnchorPoint = Vector2.new(0, 0),
                Position = UDim2.fromScale(0, 0),
                Size = UDim2.fromScale(0.5, 1),
                Transparency = 1,
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                ClipsDescendants = true,

                [Children] = {
                    scope:New("Frame")({
                        AnchorPoint = Vector2.new(0, 0),
                        Position = UDim2.fromScale(0, 0),
                        Size = UDim2.fromScale(1, 1),
                        Transparency = transparencyL,
                        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                        SizeConstraint = Enum.SizeConstraint.RelativeYY,

                        [Children] = {
                            scope:New("UIGradient")({
                                Rotation = rotationL,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.5, 0),
                                    NumberSequenceKeypoint.new(0.501, 1),
                                    NumberSequenceKeypoint.new(1, 1),
                                }),
                            }),
                        },
                    }),
                },
            }),

            scope:New("Frame")({
                Name = "Right",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.fromScale(0.5, 1),
                Transparency = 1,
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                ClipsDescendants = true,

                [Children] = {
                    scope:New("Frame")({
                        AnchorPoint = Vector2.new(1, 0),
                        Position = UDim2.fromScale(1, 0),
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                        SizeConstraint = Enum.SizeConstraint.RelativeYY,

                        [Children] = {
                            scope:New("UIGradient")({
                                Rotation = rotationR,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.5, 0),
                                    NumberSequenceKeypoint.new(0.501, 1),
                                    NumberSequenceKeypoint.new(1, 1),
                                }),
                            }),
                        },
                    }),
                },
            }),
        },
    })
end

return function(size: UDim2)
    local t = {
        scope = scoped({
            New = fusion.New,
            Value = fusion.Value,
        }),
    }

    t.Position = t.scope:Value(UDim2.fromScale(0, 0))
    t.rotationL = t.scope:Value(0)
    t.transparencyL = t.scope:Value(1)
    t.rotationR = t.scope:Value(0)
    return createUI(size, t.scope, t.Position, t.rotationL, t.transparencyL, t.rotationR), t
end
