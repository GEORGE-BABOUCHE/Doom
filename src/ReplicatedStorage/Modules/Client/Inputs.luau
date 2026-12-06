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
	Sprint = { kb = K.LeftShift, pad = K.ButtonR3, label = "SPRINT" }, -- HOLD, no stamina
	Throw = { kb = K.Q, pad = K.ButtonR1, label = "GRENADE" },
	Revive = { kb = K.F, pad = K.ButtonY, label = "REVIVE" }, -- HOLD near a downed teammate
	Medkit = { kb = K.H, pad = K.DPadDown, label = "MEDKIT" }, -- HOLD (3.5 s)
	Bandage = { kb = K.B, pad = K.DPadRight, label = "BANDAGE" }, -- HOLD (2 s)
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
local BOT: { [string]: Def } = { -- Doombot (eliminated player, GDD 10); hover = double-tap jump
	Shoot = { kb = K.MouseLeftButton, pad = K.ButtonR2, label = "SHOOT" }, -- HOLD to keep firing (server cooldown per shot)
	Dash = { kb = K.LeftShift, pad = K.ButtonB, label = "DASH" },
	XRay = { kb = K.Z, pad = K.DPadUp, label = "X-RAY" },
	Heal = { kb = K.E, pad = K.ButtonX, label = "HEAL" }, -- HOLD (4 s channel)
	Down = { kb = K.LeftControl, pad = K.ButtonL1, label = "DOWN" }, -- hover low (hold jump = hover high, any device)
}
local HERO: { [string]: Def } = { -- picked heroes REPLACE the Soldier kit (no rifle, grenade, slide, sprint, medical): M1 + 4 abilities + ultimate
	Attack = { kb = K.MouseLeftButton, pad = K.ButtonR2, label = "ATK" }, -- M1, HOLD to repeat
	Ab1 = { kb = K.One, pad = K.ButtonL1, label = "1" }, -- HOLD for Block
	Ab2 = { kb = K.Two, pad = K.ButtonL2, label = "2" },
	Ab3 = { kb = K.Three, pad = K.DPadLeft, label = "3" },
	Ab4 = { kb = K.Four, pad = K.DPadUp, label = "4" },
	Ult = { kb = K.V, pad = K.ButtonL3, label = "ULT" },
	Down = { kb = K.LeftControl, pad = K.ButtonB, label = "DOWN" }, -- Iron Man flight descent (ascend = hold jump, any device)
}
Inputs.Soldier, Inputs.Doom, Inputs.Bot, Inputs.Hero = SOLDIER, DOOM, BOT, HERO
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
	local bot = context("Bot", BOT, player, actions)
	local hero = context("Hero", HERO, player, actions)
	local function refresh()
		local role = player:GetAttribute("Role")
		soldier.Enabled = role == "Soldier" and player:GetAttribute("HeroPick") == nil -- the lobby (no role / "Lobby") has no kit
		doom.Enabled = role == "Doom"
		bot.Enabled = role == "Doombot"
		hero.Enabled = role == "Soldier" and player:GetAttribute("HeroPick") ~= nil
	end
	player:GetAttributeChangedSignal("Role"):Connect(refresh)
	player:GetAttributeChangedSignal("HeroPick"):Connect(refresh)
	refresh()
	built = actions
	return actions
end

return Inputs
