--!strict
-- Client-only game feel, driven entirely by replicated attributes (nothing here affects the simulation):
-- speed-based FOV, camera shake (Blast, taking damage, Laser), damage flash, and the crosshair hit marker.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Modules.Shared.Config)

local F = Config.Feel
local player = Players.LocalPlayer
local Feel = {}

local BASE_FOV = 70

function Feel.Start()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "Feel", false, true, 5
	local flash = Instance.new("Frame")
	flash.Size, flash.BackgroundColor3, flash.BackgroundTransparency, flash.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(200, 0, 0), 1, 0
	flash.Parent = gui
	local marker = Instance.new("Frame") -- four ticks around the crosshair
	marker.Size, marker.Position, marker.AnchorPoint, marker.BackgroundTransparency, marker.Visible = UDim2.fromOffset(34, 34), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 1, false
	marker.Parent = gui
	for _, a in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local t = Instance.new("Frame")
		t.Size, t.Position, t.AnchorPoint, t.BorderSizePixel = UDim2.fromOffset(10, 3), UDim2.fromScale(a[1], a[2]), Vector2.new(a[1], a[2]), 0
		t.Rotation = if a[1] == a[2] then 45 else -45
		t.BackgroundColor3 = Color3.new(1, 1, 1)
		t.Parent = marker
	end
	gui.Parent = player:WaitForChild("PlayerGui")

	local fov, shake, flashAlpha, markerT = BASE_FOV, 0, 0, 0
	local lastHp: number? = nil

	-- hit confirm from the server
	player:GetAttributeChangedSignal("HitSeq"):Connect(function() markerT = 0.12 end)

	-- Blast: every client near Doom shakes
	local function watchDoom(m: Instance)
		m:GetAttributeChangedSignal("BlastSeq"):Connect(function()
			local cam = workspace.CurrentCamera
			local root = (m :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
			if cam and root then
				local d = (root.Position - cam.CFrame.Position).Magnitude
				shake = math.max(shake, F.ShakeBlast * math.clamp(1 - d / 160, 0.15, 1))
			end
		end)
	end
	for _, m in CollectionService:GetTagged("DoomUnit") do watchDoom(m) end
	CollectionService:GetInstanceAddedSignal("DoomUnit"):Connect(watchDoom)

	RunService:BindToRenderStep("DoomFeel", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local cam = workspace.CurrentCamera
		if not cam then return end
		local ch = player.Character
		local isDoom = player:GetAttribute("Role") == "Doom"

		-- FOV: wider when fast
		local add = 0
		if ch then
			if ch:GetAttribute("SlidingLocal") then add = F.FovSlide end
			if isDoom then
				local mode = ch:GetAttribute("Mode")
				if mode == "Overdrive" then add = math.max(add, F.FovOverdrive) elseif mode == "Flight" then add = math.max(add, F.FovFlight) end
			end
		end
		fov += (BASE_FOV + add - fov) * (1 - math.exp(-F.FovLerp * dt))
		cam.FieldOfView = fov

		-- damage taken: shake (the red flash is HitFx's screen-edge vignette now; this full-screen frame stays clear)
		local hp = ch and ch:GetAttribute("Hp")
		if typeof(hp) == "number" then
			if lastHp and hp < lastHp - 0.5 then
				local lost = lastHp - hp
				shake = math.max(shake, F.ShakeHurt * math.clamp(lost / 30, 0.3, 1))
			end
			lastHp = hp
		else
			lastHp = nil
		end

		-- the Laser rumbles the camera for everyone near the beam
		local root = cam.CFrame.Position
		for _, m in CollectionService:GetTagged("DoomUnit") do
			if (m:GetAttribute("LaserUntil") or 0) > workspace:GetServerTimeNow() then
				local r = (m :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and (r.Position - root).Magnitude < 120 then shake = math.max(shake, F.ShakeLaser) end
			end
		end

		if shake > 0.01 then
			cam.CFrame *= CFrame.Angles(math.rad((math.random() - 0.5) * 2 * shake), math.rad((math.random() - 0.5) * 2 * shake), math.rad((math.random() - 0.5) * shake))
			shake *= math.exp(-F.ShakeDecay * dt)
		end
		flashAlpha = math.max(0, flashAlpha - dt * 1.6)
		flash.BackgroundTransparency = 1 - flashAlpha
		markerT = math.max(0, markerT - dt)
		marker.Visible = markerT > 0
	end)
end

return Feel
