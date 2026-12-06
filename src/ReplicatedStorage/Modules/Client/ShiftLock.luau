--!strict
-- Own shift lock on ALT (Left/Right Alt); the default one sits on Shift, which is sprint / run / dash here. The server turns the default
-- option off (RoundService.Start sets StarterPlayer.EnableMouseLockOption = false). While locked: the mouse is centered, the camera sits
-- over the shoulder, and the character's yaw eases toward the camera heading. It stays out of the way when something else owns the
-- character's orientation (Doom's laser, any flight): there it still locks the mouse and offsets the camera, it just does not turn the body.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Mover = require(script.Parent.Mover)

local ShiftLock = {}
local player = Players.LocalPlayer
local OFFSET, EASE = Vector3.new(1.75, 0.4, 0), 18

function ShiftLock.Start()
	local locked = false
	local applied = false -- whether we currently own AutoRotate / MouseBehavior / CameraOffset
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then locked = not locked end
	end)
	if UserInputService.TouchEnabled then -- mobile: a toggle button, one slot left of the 3-column action grid's bottom row (TouchControls)
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn = "ShiftLockButton", false
		local b = Instance.new("TextButton")
		b.Name, b.Size, b.AnchorPoint, b.Position = "Lock", UDim2.fromOffset(62, 62), Vector2.new(1, 1), UDim2.new(1, -16 - 3 * 70, 1, -120)
		b.BackgroundColor3, b.BackgroundTransparency, b.Text, b.TextScaled, b.TextColor3, b.Font = Color3.fromRGB(30, 30, 40), 0.35, "LOCK", true, Color3.new(1, 1, 1), Enum.Font.GothamBold
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = UDim.new(1, 0), b
		b.Activated:Connect(function()
			locked = not locked
			b.BackgroundColor3 = if locked then Color3.fromRGB(200, 60, 50) else Color3.fromRGB(30, 30, 40)
		end)
		b.Parent = gui
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	RunService.RenderStepped:Connect(function(dt: number)
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		-- something else already turns the body: any flight (Flight.luau eases toward the camera yaw itself) or Doom's own Laser
		local owned = ch ~= nil and (Mover.isActive() or (hum ~= nil and hum.PlatformStand) or ch:GetAttribute("Mode") == "Flight" or ch:GetAttribute("Flying") == true or ch:GetAttribute("Crawling") == true or (player:GetAttribute("Role") == "Doom" and (ch:GetAttribute("LaserUntil") :: number? or 0) > workspace:GetServerTimeNow()))
		if locked and hum and root and cam and hum.Health > 0 then
			applied = true
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			hum.CameraOffset = OFFSET
			if not owned then hum.AutoRotate = false end
			local look = cam.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if not owned and flat.Magnitude > 0.05 then
				local target = CFrame.lookAt(Vector3.zero, flat)
				local cur = root.CFrame.Rotation
				root.CFrame = CFrame.new(root.Position) * cur:Lerp(target, 1 - math.exp(-EASE * dt))
			end
		elseif applied then
			applied = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			if hum then hum.AutoRotate, hum.CameraOffset = true, Vector3.zero end
		end
	end)
end

return ShiftLock
