local Debris = game:GetService("Debris")
const CONFIG = {
    rayColor = ColorSequence.new(Color3.fromRGB(200,0,100)),
    rayWidth = 0.1,
    rayTransparency = NumberSequence.new(0),
    rayBrightness = 5,
    ShapeColor = Color3.fromRGB(100,0,200),
    ShapeTransparency = 0.7,
    LifeTime = 2
}


local EasyCast = {}
EasyCast.visualizerID = 1
export type Optionals = {
    params: RaycastParams?,
    debug:  boolean?,
    config: VisualizationConfig?
}
export type EasyCast = typeof(EasyCast)
export type VisualizationConfig = typeof(CONFIG)

--//RayCasting
function EasyCast.rayCast(self: EasyCast,origin: Vector3, direction: Vector3,optionals: Optionals?)

    local result = workspace:Raycast(origin, direction,optionals.params)
    local hitPos = if result then origin + direction.Unit * result.Distance else origin + direction
    if optionals and optionals.debug then self:VisualizeRay(origin, hitPos,optionals.config) end
    return result
end

function EasyCast.VisualizeRay(self: EasyCast,origin: Vector3, hit: Vector3,config: VisualizationConfig?)
    config = config or CONFIG

    local container = Instance.new("Folder"); container.Name = self.visualizerID;container.Parent = self.RayContrainer
    Debris:AddItem(container,config.LifeTime or CONFIG.LifeTime)

    local originAtt = Instance.new("Attachment"); originAtt.Name = "origin"; originAtt.WorldPosition = origin; originAtt.Parent = container
    local hitAtt = Instance.new("Attachment"); hitAtt.Name = "hit"; hitAtt.WorldPosition = hit; hitAtt.Parent = container
    local beam = Instance.new("Beam")
    beam.Attachment0 = originAtt
    beam.Attachment1 = hitAtt

    beam.Color = config.rayColor or CONFIG.rayColor
    beam.Transparency = config.rayTransparency or CONFIG.rayTransparency
    beam.Brightness = config.rayBrightness or CONFIG.rayBrightness
    beam.Width0 = config.rayWidth or CONFIG.rayWidth
    beam.Width1 = config.rayWidth or CONFIG.rayWidth

    beam.FaceCamera = true
    beam.Parent = container

    self.visualizerID += 1
end

--//BlockCasting
function EasyCast.blockCast(self: EasyCast,cframe: CFrame, size: Vector3, direction: Vector3, optionals: Optionals?)
   local result = workspace:Blockcast(cframe, size, direction,optionals.params)
   local hitCFrame = if result then cframe + direction.Unit * result.Distance else cframe + direction
   if optionals and optionals.debug then self:VisualizeBlock(hitCFrame,size,optionals.config) end
   return result
end

function EasyCast.VisualizeBlock(self: EasyCast, hit: CFrame, size: Vector3 ,config: VisualizationConfig?)
    config = config or CONFIG

    local container = Instance.new("Folder"); container.Name = self.visualizerID;container.Parent = self.ShapeContrainer
    Debris:AddItem(container,config.LifeTime or CONFIG.LifeTime)

    local part = Instance.new("Part")
    part.Size = size
    part.CFrame = hit

    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false

    part.Transparency = config.ShapeTransparency or CONFIG.ShapeTransparency
    part.Color = config.ShapeColor or CONFIG.ShapeColor

    part.Parent = container
    self.visualizerID += 1
end

--//SphereCasting
function EasyCast.sphereCast(self: EasyCast, origin: Vector3, radius: number, direction: Vector3, optionals: Optionals?)
    local result = workspace:Spherecast(origin, radius, direction)
    local hitPos = if result then origin + direction.Unit * result.Distance else origin + direction
    if optionals and optionals.debug then self:VisualizeSphere(hitPos, radius,optionals.config) end
    return result
end

function EasyCast.VisualizeSphere(self: EasyCast, hit: Vector3, radius: number ,config: VisualizationConfig?)
    config = config or CONFIG

    local container = Instance.new("Folder"); container.Name = self.visualizerID;container.Parent = self.ShapeContrainer
    Debris:AddItem(container,config.LifeTime or CONFIG.LifeTime)

    local part = Instance.new("Part")
    part.Shape = Enum.PartType.Ball
    part.Size = Vector3.one * radius*2
    part.Position = hit

    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false

    part.Transparency = config.ShapeTransparency
    part.Color = config.ShapeColor

    part.Parent = container
    self.visualizerID += 1
end



if not workspace:FindFirstChild("EasyCast") then
    EasyCast.MainContainer = Instance.new("Folder")
    EasyCast.MainContainer.Name = "EasyCast"
    EasyCast.MainContainer.Parent = workspace

    EasyCast.RayContrainer = Instance.new("Folder")
    EasyCast.RayContrainer.Name = "Rays"
    EasyCast.RayContrainer.Parent = EasyCast.MainContainer

    EasyCast.ShapeContrainer = Instance.new("Folder")
    EasyCast.ShapeContrainer.Name = "Shapes"
    EasyCast.ShapeContrainer.Parent = EasyCast.MainContainer
end
return EasyCast
