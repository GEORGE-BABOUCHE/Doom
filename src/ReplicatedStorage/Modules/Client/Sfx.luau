--!strict
-- Sound effects (client only). One table of sounds, `Sfx.play(name, where?)` (where = a part / position = 3D, nil = 2D),
-- plus the global hooks: grenade / ability Explosion instances, the local hit marker (HitSeq), Cash earned (RoundEarned),
-- the round result, and every GUI button click. Character one-shots (shots, punches, Blast, lasers, hits, downs, takeoffs)
-- are triggered by CharacterAnim, which already watches those replicated attributes.
-- Ids: Roblox built-ins (rbxasset://sounds, ship with every client) + free Creator Store SFX (ProSoundEffects where possible);
-- every id was checked to load (ContentProvider) on 2026-12-06. Swap an id here to change a sound everywhere.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local NetWorkEvents = require(ReplicatedStorage.NetWorking.NetWorkEvents)

local Sfx = {}
type Def = { id: string, vol: number, len: number?, speed: number?, gap: number? } -- gap: min seconds between two plays (same key)
local DEFS: { [string]: Def } = {
	Shot = { id = "rbxassetid://113450029049580", vol = 0.45 }, -- Semi auto rifle gunshot
	Blast = { id = "rbxassetid://138533090376585", vol = 0.9 }, -- Explosion Blast Impact Boom
	Explosion = { id = "rbxassetid://138533090376585", vol = 0.7, speed = 1.15 },
	Hit = { id = "rbxassetid://132504023010884", vol = 0.4, gap = 0.12 }, -- Punch Impact 1
	HeavyHit = { id = "rbxassetid://79476956608476", vol = 0.7, len = 1.2, gap = 0.5 }, -- Hit / Impact / Downslam
	Slam = { id = "rbxassetid://79476956608476", vol = 0.9 },
	Swing = { id = "rbxasset://sounds/swordslash.wav", vol = 0.35, speed = 1.2 },
	Chains = { id = "rbxasset://sounds/unsheath.wav", vol = 0.6, speed = 0.8 },
	Zap = { id = "rbxassetid://136548656069038", vol = 0.4, len = 0.45, speed = 1.3 }, -- Laser beam 01 (short cut)
	LaserLoop = { id = "rbxassetid://126321934365548", vol = 0.35 }, -- Laser Beam Loop V2 (looped while a laser is on)
	Takeoff = { id = "rbxassetid://9113079624", vol = 0.5, len = 1.6 }, -- Airy Pass By (ProSoundEffects)
	Debris = { id = "rbxassetid://9118690959", vol = 0.5, len = 1.5 }, -- Rocks Movement (ProSoundEffects)
	Down = { id = "rbxasset://sounds/uuhhh.mp3", vol = 0.6 },
	HitMarker = { id = "rbxasset://sounds/clickfast.wav", vol = 0.35, speed = 1.4 },
	Click = { id = "rbxasset://sounds/button.wav", vol = 0.3 },
	Cash = { id = "rbxasset://sounds/electronicpingshort.wav", vol = 0.3, speed = 1.2 },
	Win = { id = "rbxasset://sounds/victory.wav", vol = 0.6 },
	Lose = { id = "rbxasset://sounds/bass.wav", vol = 0.6, speed = 0.7 },
}
-- Music (APMOfficial = Roblox's licensed library): crossfades on the round phase. Lobby/Prep/results = Lobby.
local MUSIC = { Lobby = "rbxassetid://9043602056", Combat = "rbxassetid://9046506025" } -- "Ghost Ship" (gothic fantasy), "Imminent Closure" underscore (Heroes & Villains)
local MUSIC_VOL = 0.35
local THROTTLE = 0.06 -- the same sound at the same place at most this often (rifle hits on Doom, debris bursts)
local last: { [string]: number } = {}

local group = Instance.new("SoundGroup")
group.Name, group.Volume, group.Parent = "Sfx", 0.8, SoundService

-- Plays `name` once. `where`: a BasePart (sound follows it) or a world position (3D), nil = 2D (UI).
function Sfx.play(name: string, where: (BasePart | Vector3)?, key: any?): Sound?
	local d = DEFS[name]
	if not d then return nil end
	local now = os.clock()
	local k = `{name}{tostring(key or where)}`
	if (last[k] or 0) > now - (d.gap or THROTTLE) then return nil end
	last[k] = now
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.SoundGroup = d.id, d.vol, group
	s.PlaybackSpeed = (d.speed or 1) * (0.93 + math.random() * 0.14) -- small variation so repeats do not tire the ear
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 12, 320
	if typeof(where) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition, a.Parent = where, workspace.Terrain
		s.Parent = a
		Debris:AddItem(a, d.len or 4)
	elseif where then
		s.Parent = where
		Debris:AddItem(s, d.len or 4)
	else
		s.Parent = SoundService
		Debris:AddItem(s, d.len or 4)
	end
	s:Play()
	return s
end

-- A looped sound on a part (lasers); returns it so the caller can :Destroy() it when the loop ends.
function Sfx.loop(name: string, part: BasePart): Sound?
	local d = DEFS[name]
	if not d then return nil end
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.Looped, s.SoundGroup = d.id, d.vol, true, group
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 12, 320
	s.Parent = part
	s:Play()
	return s
end

function Sfx.Start()
	local player = Players.LocalPlayer
	local music = Instance.new("SoundGroup")
	music.Name, music.Volume, music.Parent = "Music", 0.6, SoundService
	local tracks: { [string]: Sound } = {}
	for k, id in MUSIC do
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Looped, s.Volume, s.SoundGroup, s.Parent = "Music" .. k, id, true, 0, music, SoundService
		tracks[k] = s
	end
	local function score()
		local want = if workspace:GetAttribute("Phase") == "Combat" then "Combat" else "Lobby"
		for k, s in tracks do
			local on = k == want
			if on and not s.IsPlaying then s:Play() end
			TweenService:Create(s, TweenInfo.new(1.5), { Volume = if on then MUSIC_VOL else 0 }):Play()
		end
	end
	workspace:GetAttributeChangedSignal("Phase"):Connect(score)
	score()
	-- grenades and any other Explosion effect (SoldierService puts a visual-only Explosion in workspace)
	workspace.ChildAdded:Connect(function(c)
		if c:IsA("Explosion") then
			Sfx.play("Explosion", c.Position)
			Sfx.play("Debris", c.Position)
		end
	end)
	player:GetAttributeChangedSignal("HitSeq"):Connect(function() Sfx.play("HitMarker") end)
	local earned = (player:GetAttribute("RoundEarned") :: number?) or 0
	player:GetAttributeChangedSignal("RoundEarned"):Connect(function()
		local v = (player:GetAttribute("RoundEarned") :: number?) or 0
		if v > earned then Sfx.play("Cash") end
		earned = v
	end)
	NetWorkEvents.Round.Result.OnClientEvent:Connect(function(winner: string)
		local role = player:GetAttribute("Role")
		local mine = if role == "Doom" or role == "Doombot" then "Doom" else "Survivors"
		Sfx.play(if winner == mine then "Win" else "Lose")
	end)
	-- every button click in the menus (Hud panels, admin); not the touch action buttons, which are gameplay
	task.spawn(function()
		local pg = player:WaitForChild("PlayerGui")
		local function hook(d: Instance)
			if d:IsA("GuiButton") and (d:FindFirstAncestor("Hud") or d:FindFirstAncestor("AdminPanel")) then d.Activated:Connect(function() Sfx.play("Click") end) end
		end
		for _, d in pg:GetDescendants() do hook(d) end
		pg.DescendantAdded:Connect(hook)
	end)
end

return Sfx
