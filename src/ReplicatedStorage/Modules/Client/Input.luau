
export type InputBindingProperties = {
    KeyCode: Enum.KeyCode?,
    PrimaryModifier: Enum.KeyCode?,
    SecondaryModifier: Enum.KeyCode?,
    UIButton: GuiButton?,
    Scale : number?,
    Vector2Scale: Vector2?,
    Vector3Scale: Vector3?,
} 
export type BindingsProperties = {
    PC: InputBindingProperties?,
    Mobile: InputBindingProperties?,
    Controller: InputBindingProperties?,
}
local Input = {}
Input.Contexts = {}
Input.Inputs = {}
local function createInputObjects(): (InputAction, { PC: InputBinding, Mobile: InputBinding, Controller: InputBinding })
    local inputAction = Instance.new("InputAction")
    local bindings = {
        PC = Instance.new("InputBinding"),
        Mobile = Instance.new("InputBinding"),
        Controller = Instance.new("InputBinding")
    }
    return inputAction, bindings
end

function Input.newContext(contextName: string,priority: number?,sink: boolean?)
    local context = Instance.new("InputContext")
    context.Name = contextName
    context.Priority = priority or 1000
    context.Sink = sink or false
    Input.Contexts[contextName] = context
    context.Parent = script
    return context
end

function Input.newInput(inputType: Enum.InputActionType, bindingsProperties: BindingsProperties,context: string,inputName: string)
    local inputAction, bindings = createInputObjects()
    inputAction.Name = inputName
    inputAction.Type = inputType 
    for platform, properties in pairs(bindingsProperties) do
        for key, value in pairs(properties) do
            bindings[platform][key] = value
        end
        bindings[platform].Parent = inputAction
    end
    if not Input.Contexts[context] then
        Input.newContext(context)
    end
    inputAction.Parent = Input.Contexts[context]
    Input.Inputs[inputName] = {
        inputAction = inputAction,
        bindings = bindings,
        context = context,
    }
    return Input.Inputs[inputName]
end

return Input
