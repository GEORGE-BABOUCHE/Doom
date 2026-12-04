--!strict
-- Input Action System tree, built at runtime under the LocalPlayer (no place edits). One action per intent, one
-- context per role (the one for the current Role is enabled), one binding per device. EVERY key lives here:
-- keyboard/mouse, gamepad. Touch buttons are created by TouchControls and attached with Inputs.bindButton.
-- Flight is not an action: it is a double tap of the platform's jump (see DoomController).
local Players = game:GetService("Players")

local Inputs = {}
export type Actions = { [string]: InputAction }

local K = Enum.KeyCode
type Def = { kb: Enum.KeyCode, pad: Enum.KeyCode?, label: string }

-- label = text on the touch button; pad = gamepad button.
local SOLDIER: { [string]: Def } = {
	Fire = { kb = K.MouseLeftButton, pad = K.ButtonR2, label = "FIRE" }, -- hold
	Reload = { kb = K.R, pad = K.ButtonX, label = "RELOAD" },
	Slide = { kb = K.C, pad = K.ButtonB, label = "SLIDE" }, -- HOLD, release to stop
	Throw = { kb = K.Q, pad = K.ButtonR1, label = "GRENADE" },
}
local DOOM: { [string]: Def } = {
	Punch = { kb = K.MouseLeftButton, pad = K.ButtonR2, label = "PUNCH" }, -- hold
	Laser = { kb = K.Q, pad = K.ButtonL2, label = "LASER" },
	Blast = { kb = K.E, pad = K.ButtonX, label = "BLAST" },
	Chains = { kb = K.R, pad = K.ButtonY, label = "CHAINS" },
	Shield = { kb = K.T, pad = K.ButtonL1, label = "SHIELD" }, -- toggle
	XRay = { kb = K.Z, pad = K.DPadUp, label = "X-RAY" },
	Overload = { kb = K.V, pad = K.ButtonR1, label = "OVERLOAD" },
	Run = { kb = K.LeftShift, pad = K.ButtonL3, label = "RUN" }, -- hold on the ground = Overdrive
	Ascend = { kb = K.Space, pad = K.ButtonA, label = "UP" }, -- flight altitude (touch uses the normal jump button)
	Descend = { kb = K.LeftControl, pad = K.ButtonB, label = "DOWN" },
}
Inputs.Soldier, Inputs.Doom = SOLDIER, DOOM
Inputs.TouchSkip = { DoomAscend = true } -- no extra touch button: the default jump button ascends

local function context(name: string, map: { [string]: Def }, parent: Instance, actions: Actions): InputContext
	local ctx = Instance.new("InputContext")
	ctx.Name, ctx.Enabled, ctx.Parent = name, false, parent
	for intent, def in map do
		local a = Instance.new("InputAction")
		a.Name, a.Type, a.Parent = intent, Enum.InputActionType.Bool, ctx
		local kb = Instance.new("InputBinding")
		kb.Name, kb.KeyCode, kb.Parent = "Keyboard", def.kb, a
		if def.pad then
			local pad = Instance.new("InputBinding")
			pad.Name, pad.KeyCode, pad.Parent = "Gamepad", def.pad, a
		end
		actions[name .. intent] = a
	end
	return ctx
end

-- Adds a touch binding: a live GuiButton in PlayerGui drives the same action.
function Inputs.bindButton(action: InputAction, button: GuiButton)
	local b = Instance.new("InputBinding")
	b.Name, b.UIButton, b.Parent = "Touch", button, action
	return b
end

-- Returns the actions keyed "<Context><Intent>", e.g. actions.SoldierFire, actions.DoomLaser.
local built: Actions? = nil
function Inputs.Start(): Actions
	if built then return built end
	local player = Players.LocalPlayer
	local actions: Actions = {}
	local soldier = context("Soldier", SOLDIER, player, actions)
	local doom = context("Doom", DOOM, player, actions)
	local function refresh()
		local role = player:GetAttribute("Role")
		soldier.Enabled = role ~= "Doom"
		doom.Enabled = role == "Doom"
	end
	player:GetAttributeChangedSignal("Role"):Connect(refresh)
	refresh()
	built = actions
	return actions
end

return Inputs
