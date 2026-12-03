local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Input = require(ReplicatedStorage.Modules.Client.Input)

local RunBindingProperties :Input.BindingsProperties = {
    PC = {
        KeyCode = Enum.KeyCode.LeftControl
    },
    Controller = {
        KeyCode = Enum.KeyCode.ButtonL3
    },
}
local CrouchBindingProperties :Input.BindingsProperties = {
    PC = {
        KeyCode = Enum.KeyCode.C
    },
    Controller = {
        KeyCode = Enum.KeyCode.ButtonR3
    },

}
local MouseBindingProperties :Input.BindingsProperties = {
    PC = {
        KeyCode = Enum.KeyCode.MouseLeftButton
    },
    Controller = {
        KeyCode = Enum.KeyCode.ButtonR2
    },

}

local InputHandler = {}
InputHandler.loaded = false
InputHandler.intent = {
    Run = false,
    Crouch = false,
    Jump = false,
    click = false,
}
InputHandler.param = {
    RunHold = true, --//If the Input is Hold or Toggle to Run
    CrouchHold = true, --//If the Input is Hold or Toggle to Crouch
}
export type InputHandler = typeof(InputHandler)

function InputHandler.init(self: InputHandler)

    Input.newContext("Gameplay")

    local RunInputs = Input.newInput(Enum.InputActionType.Bool, RunBindingProperties, "Gameplay", "Running").inputAction.StateChanged:Connect(function(value)
    	if self.param.RunHold then
    	    self.intent.Run = value
    	elseif value then
    	   self.intent.Run = not self.intent.Run
    	end
    end)
    local CrouchInputs = Input.newInput(Enum.InputActionType.Bool, CrouchBindingProperties, "Gameplay", "Crouching").inputAction.StateChanged:Connect(function(value)
    	if self.param.CrouchHold then
    	    self.intent.Crouch = value
    	elseif value then
    	   self.intent.Crouch = not self.intent.Crouch
    	end
    end)
    local ClickInputs = Input.newInput(Enum.InputActionType.Bool,MouseBindingProperties,"Gameplay","Click").inputAction.StateChanged:Connect(function(value)
        self.intent.click = value
    end)
    UserInputService.JumpRequest:Connect(function()
        self.intent.Jump = true
    end)

end
warn("Loading InputHandler")


return InputHandler
