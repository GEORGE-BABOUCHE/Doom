--!strict
-- Numbers come from the Complete GDD (GDD-Notes). Values marked "placeholder" are not in the GDD: tune by playtest.
return {
	Names = { Doom = "Doom", Soldier = "Soldier" }, -- display names only; heroes will use codenames from here too

	Soldier = {
		Hp = 100, -- placeholder (GDD silent)
		WalkSpeed = 16, -- placeholder
		Rifle = { Damage = 14, Rate = 9, Mag = 30, Reload = 2.0, Range = 300, SpreadDeg = 0.6 }, -- spread is a placeholder
		-- GDD: 0.6 s, 4.5 s cooldown (we use 2.0 s, see Decisions). Hold the key to slide; release to stop early. Speed eases from Speed down to walk speed;
		-- the heading can turn TurnDegPerSec. Speed/turn are placeholders.
		Slide = { Duration = 0.6, Cooldown = 2.0, Speed = 34, TurnDegPerSec = 110, HipDrop = 1.2 }, -- user: the GDD 4.5 s cooldown felt too long
		Sprint = { SpeedMult = 1.45 }, -- hold Shift: no stamina (user request); placeholder speed
		Explosive = { Damage = 90, Radius = 10, Charges = 2, Recharge = 18, Fuse = 1.4, Speed = 70, GravityScale = 0.25 }, -- fuse/speed/gravity placeholders
	},

	Doom = {
		Hp = 10000, -- placeholder (user: decided by playtesting). 3 soldiers can do ~380 DPS at perfect aim, so 5000 melts.
		WalkSpeed = 16, -- placeholder
		Scale = 2, -- placeholder size
		Punch = { Damage = { 30, 30, 45 }, Swing = 0.5, Range = 9, BoxWidth = 9, BoxHeight = 9, ComboReset = 1.2 }, -- hitbox in unscaled studs (x Doom scale); placeholders
		Laser = { Damage = 18, Tick = 0.2, Duration = 3.5, Cooldown = 14, Range = 220, TurnDegPerSec = 45, MoveMult = 0.35, Bleed = "Severe", Radius = 0.6, CarveRadius = 4, CarveDamage = 150 }, -- turn rate/range/carve placeholders
		Blast = { Inner = 65, Outer = 35, InnerRadius = 12, OuterRadius = 26, Cooldown = 16, Bleed = "Moderate" }, -- radii placeholders
		Fuel = { Max = 100, OverdriveDrain = 12, FlightDrain = 10, RegenDelay = 1.5, RegenWalk = 14, RegenStill = 22 }, -- GDD; FlightDrain 20 -> 10 by user (10 s of flight)
		Overdrive = { Speed = 46, DestroyRadius = 8, DestroyDamage = 1000 }, -- speed/radius/damage placeholders
		Flight = { Speed = 55, Vertical = 38, Ceiling = 220, DestroyRadius = 8, Accel = 5, DoubleTapSeconds = 0.3 }, -- GDD ceiling ~220; speeds placeholders
		Shield = { Capacity = 450, Cooldown = 18 }, -- GDD (capacity scales with 3+ heroes later)
		-- Chains STUN: the target is rooted to the ground (no move, no jump, abilities blocked) until the chain breaks (Hp, chipped by
		-- rifle shots) or StunSeconds pass. Range/cone/stun time are placeholders.
		Chains = { Range = 70, Hp = 80, Cooldown = 15, StunSeconds = 3, Bleed = "Moderate" },
		XRay = { Duration = 6, Cooldown = 16 }, -- GDD
		Overload = { Max = 100, Duration = 15, DamageMult = 1.3, BlastRadiusMult = 1.25, FuelDrainMult = 0.7, GainSoldier = 2, GainHero = 4, GainElimination = 15, GainVoxelCluster = 1, GainDoombot = 1 }, -- GDD
	},

	-- GDD 6: drain per second and auto-clot seconds. Drain uses the midpoint of the GDD range.
	Bleed = {
		Light = { Drain = 1.5, Clot = 8 },
		Moderate = { Drain = 3.5, Clot = 15 },
		Severe = { Drain = 7, Clot = 25 },
	},
	-- Downed/revive (GDD: revive 4 s channel; the rest is a placeholder, see Plans/Phase3-Medical-Conversion)
	Medical = { BleedOut = 25, ReviveSeconds = 4, ReviveRange = 6, ReviveHp = 30, CrawlSpeed = 3,
		Medkit = { Seconds = 3.5, Heal = 50, Uses = 2 }, Bandage = { Seconds = 2.0, Uses = 3 } }, -- GDD 5: medkit +50 hp/stops bleeding/limbs, bandage stops Light+Moderate
	-- GDD 6 effects; the multipliers are placeholders.
	Injury = {
		Arm = { SpreadMult = 2.0, ReloadMult = 1.5 },
		Leg = { SpeedMult = 0.6, SlideCooldownMult = 1.5 },
	},

	Voxel = {
		WallHp = 100, -- damage that carves a hit's full radius (less = smaller hole)
		Size = 4, -- smallest piece a carve leaves (fewer parts per hit; measured on the tower: 2 -> 66 parts, 3 -> 48, 4 -> 20, 6 -> 11). GDD: 4
		VoidY = -50, -- GDD: 20 studs below the lowest walkable floor (castle catacombs at -30)
		DebugBlast = { Radius = 12, Damage = 150 }, -- press G in Studio to blast where you aim
	},

	Map = "DoomsCastle", -- ServerStorage.Maps.<name> (with its own Lighting folder), cloned into workspace at server start (VoxelService)

	-- Lobby: a small hall far from the arena (workspace.Lobby, saved in the place, Persistent streaming) for waiting and dead players.
	-- Spawn = fallback when no part is tagged LobbySpawn; DeathCam = seconds a dead player watches their body before moving there.
	Lobby = { Spawn = Vector3.new(0, 424, 900), DeathCam = 3, CorpseLinger = 2 },

	-- GDD 15 payouts (shared currency "Cash"). Doom survival bonuses: not defined in the GDD yet. Hero prices = Heroes[id].Unlock.
	Economy = { DamagePerCash = 20, Revive = 35, SurvivorWin = 120, DoomKillSoldier = 30, DoomKillHero = 70, DoomWipe = 150,
		BotHit = 5, BotInterrupt = 20, BotRepair = 15, -- Doombot: per Small Beam hit, per heal/revive channel it breaks, per finished repair (X-ray assist: not wired)
		TrialsPerDay = 3, -- GDD 19: hero trial tickets, reset at midnight UTC; one ticket = one round as a locked hero
		-- GDD 21 daily quests (reset at midnight UTC); every quest done 3 days in a row = 1.5x quest rewards (Payouts.streakMult)
		Quests = {
			{ Id = "Rounds", Text = "Play 3 rounds", Goal = 3, Reward = 150 },
			{ Id = "DamageDoom", Text = "Deal 5,000 damage to Doom", Goal = 5000, Reward = 200 },
			{ Id = "Revives", Text = "Revive 2 teammates", Goal = 2, Reward = 150 },
			{ Id = "DoombotRound", Text = "Play a round as a Doombot", Goal = 1, Reward = 100 },
			{ Id = "SurvivorWin", Text = "Win a round as a Survivor", Goal = 1, Reward = 250 },
			{ Id = "DoomSurvive", Text = "Survive a round as Doom", Goal = 1, Reward = 300 },
		},
	},

	Round = {
		MinPlayers = 1, -- 1 = solo testing (see AdminPanel)
		LobbySeconds = 15, -- intermission in the lobby between rounds (placeholder)
		PrepSeconds = 20, -- placeholder
		CombatSeconds = 300, -- placeholder; GDD payout assumes ~5 minute matches. Expiry = draw until defined.
		ConclusionSeconds = 10,
		RewardsSeconds = 5,
		DoomSpawn = Vector3.new(0, 63, -340), -- fallbacks: the map's DoomSpawn / SurvivorSpawn tagged parts win (Shared/MapPoint)
		SurvivorSpawn = Vector3.new(0, 3, 362),
		RespawnDelay = 3, -- outside Combat only
	},

	Combat = { MaxOriginDrift = 10 }, -- studs between claimed and server position
	-- Movement guard (AntiCheatService, GDD 26): horizontal distance per Sample s vs the allowed speed * Slack + Extra studs (+ ping);
	-- a breach rubber-bands to the last good spot and adds 1 suspicion (decays ScoreDecay/s); FlagScore logs a warning.
	MoveGuard = { Sample = 0.5, Slack = 1.3, Extra = 3, Grace = 0.75, BoostKeep = 2.5, MaxPing = 0.5, ScoreDecay = 0.25, FlagScore = 6 }, -- BoostKeep: s an authorised move's budget waits for late physics

	-- Heroes (GDD 7). User decision 2026-12-04: keep the real names. Ids are stable internal keys; Name is the display string.
	-- Hp, UltChargeSeconds, stagger numbers and every ability number below are PLACEHOLDERS (the GDD gives none for Captain America).
	-- Heroes keep the Soldier loadout (rifle, slide, medical); hero keys are 1-4 + V so they never clash with it.
	Hero = { Hp = 150, UltChargeSeconds = 60, CCImmunity = 2, StaggerSpeedMult = 0.35 },
	-- GDD 12 ragdoll + launch (range midpoints): Secs ragdolled, Studs thrown (45 deg arc). Shares the stagger CC immunity. Hero rows hit
	-- Doombots only (Doom keeps his stagger). BlockMult = knockback taken through Captain's front block.
	-- shortcut: "Laser sustained" (1 s, 10-15 studs) is not wired: the GDD does not say how long is sustained; add once decided.
	Launch = { Punch3 = { Secs = 1.5, Studs = 20 }, OverloadPunch = { Secs = 2.5, Studs = 60 }, Blast = { Secs = 2, Studs = 37.5 },
		Leap = { Secs = 2, Studs = 37.5 }, Bifrost = { Secs = 2.5, Studs = 60 }, BlockMult = 0.5,
		Explosion = { Secs = 1.5, Studs = 20 } }, -- not in GDD 12: grenade, Iron missiles + Hulkbuster blasts, Blast outer ring (placeholder)
	Heroes = {
		Captain = {
			Name = "Captain America", Slots = 2, Unlock = 1000, NoRifle = true, M1 = "Shield Strike", -- his weapon is his shield: no rifle, no grenade
			Abilities = { "Vibranium Block", "Shield Throw", "Shield Bash", "Avengers Rally" }, Ult = "Peak Conditioning",
			Aura = { Range = 30, ReloadMult = 0.8, ReviveMult = 0.7, BleedMult = 0.8 }, -- passive: nearby Soldiers reload/revive faster, bleed less
			Block = { Seconds = 2, Cooldown = 6, ArcDeg = 120, SpeedMult = 0.6 }, -- timed block (no stamina); the cooldown starts when it ends
			-- Cooldown starts when the shield is back; until then Captain cannot block, throw or bash. Speed = shield flight speed (studs/s).
			Throw = { Cooldown = 2, Speed = 60, Range = 60, Radius = 1, Damage = 40, Ricochets = 3, RicochetRange = 22, RicochetDamage = 30, StaggerSeconds = 0.8, WeakBotHp = 60 },
			Melee = { Cooldown = 0.5, Range = 6, Width = 6, Damage = { 12, 12, 22 }, ComboReset = 1.2 }, -- M1: shield strikes (not while blocking or while the shield is away)
			Bash = { Cooldown = 10, Range = 7, Width = 8, Damage = 35, Lunge = 45, StaggerSeconds = 0.6 },
			Rally = { Cooldown = 25, Seconds = 8, Range = 30, DamageMult = 0.8 },
			Peak = { Seconds = 12, SpeedMult = 1.25, DamageMult = 1.3, AllySpeedMult = 1.1 },
		},
		-- Rule for every hero: the kit IS the weapon (NoRifle: no rifle, no grenade). All numbers are placeholders.
		Spider = {
			Name = "Spider-Man", Slots = 1, Unlock = 1500, NoRifle = true, M1 = "Melee Combo", Hp = 130,
			Abilities = { "Web Swing", "Web Shooters", "Web Bomb", "Web Strike" }, Ult = "Maximum Spider",
			Sense = { Range = 150, Seconds = 1.5 }, -- passive: warns of Doom's attacks (direction flash)
			Melee = { Cooldown = 0.35, Range = 6, Width = 6, Damage = { 9, 9, 15 }, ComboReset = 1.0 }, -- M1
			Swing = { Range = 110, Speed = 95, Cooldown = 3, MissCooldown = 1 }, -- grappling hook: HOLD to reel to the anchor at Speed, release to let go; a miss costs MissCooldown
			Shooter = { Cooldown = 0.7, Range = 70, Radius = 0.5, Damage = 4, Slow = 0.85, MaxStacks = 5, StackSeconds = 4, BindSeconds = 3, WeakBotHp = 60 },
			Bomb = { Cooldown = 18, Range = 60, Radius = 10, StunSeconds = 1.2, BotRoot = 3.5 },
			Strike = { Cooldown = 10, Range = 50, Radius = 1.5, Speed = 90, Damage = 30, Bounce = 40, BounceSeconds = 0.18 },
			Max = { Seconds = 5, Range = 30, Tick = 0.25, Damage = 15, DoomSlow = 0.4, BotRoot = 5, SpeedMult = 1.3 },
		},
		Hulk = {
			Name = "Hulk", Slots = 1, Unlock = 2000, NoRifle = true, M1 = "Smash Punch", Hp = 280,
			Abilities = { "Hulk Smash", "Gamma Leap", "Thunderclap", "Boulder Throw" }, Ult = "Worldbreaker",
			Rage = { GainDealt = 8, GainTakenPerHp = 0.25, Decay = 2.5, DamageMult = 0.5, RegenHp = 4 }, -- passive: at full Rage +50% damage, +4 hp/s, immune to Light+Moderate bleed (always)
			Smash = { Cooldown = 8, Reach = 7, Radius = 14, Damage = 40, CarveRadius = 6, CarveDamage = 250, Slow = 0.6, SlowSeconds = 3, FlattenHp = 60 },
			Melee = { Cooldown = 0.5, Range = 7, Width = 7, Damage = { 20, 20, 35 }, ComboReset = 1.2, Carve = 4, CarveDamage = 150 }, -- M1 punches break voxels
			-- Gamma Leap: HOLD to charge (meter), the jump happens on RELEASE; longer hold = farther/higher and a bigger landing shockwave. { min, max } by charge.
			Leap = { Cooldown = 7, MaxCharge = 1.5, Forward = { 22, 60 }, Up = { 50, 95 }, Seconds = 0.12, Radius = { 12, 45 }, Damage = { 20, 110 }, Carve = { 5, 22 }, CarveDamage = 300, Duration = 0.5, Steps = 8, PreviewScale = 0.3 }, -- landing = an explosion whose hit and break radius SPREAD over Duration, up to Radius (set by the charge); the preview ring is drawn at PreviewScale of it
			Clap = { Cooldown = 12, Range = 30, Width = 18, Damage = 25, StaggerSeconds = 0.8, Push = 45, Carve = 5, CarveDamage = 250, CarveStep = 6 }, -- reaches Range whatever it hits, breaking walls all along
			-- Boulder Throw: HOLD to charge (meter + trajectory), throw on RELEASE. It flies the full Range through anything (no stop on hit), smashing walls
			-- and hurting each enemy it passes once. Charge scales { min, max }: rock radius, damage, carve radius.
			Boulder = { Cooldown = 12, MaxCharge = 1.2, Speed = 65, Range = 90, Radius = { 2, 4.5 }, Damage = { 40, 110 }, Carve = { 3, 7 }, CarveDamage = 300, Step = 5 },
			World = { Seconds = 15, DamageTaken = 0.6, CarveMult = 1.5, StaggerSeconds = 1.2 }, -- 40% damage reduction; Smash/Thunderclap stagger Doom and carve more
		},
		Thor = {
			Name = "Thor", Slots = 1, Unlock = 2500, NoRifle = true, M1 = "Mjolnir Swing", Hp = 200,
			Abilities = { "Mjolnir Throw", "Hammer Flight", "Lightning Strike", "Storm Aura" }, Ult = "Bifrost Slam",
			Charge = { Max = 5, ShieldMult = 1.5, ArcRadius = 15, ArcDamage = 20 }, -- passive: each ability hit stacks; full = bonus vs Doom's shield + arcs to nearby bots
			Melee = { Cooldown = 0.55, Range = 7, Width = 7, Damage = { 18, 18, 30 }, ComboReset = 1.3, Carve = 4, CarveDamage = 250 }, -- M1: Mjolnir swings (needs the hammer in hand)
			Throw = { Cooldown = 6, Speed = 70, RecallSeconds = 0.3, Range = 80, Radius = 3, Damage = 80, RecallDamage = 40, AutoRecall = 0.5, Carve = 4, CarveDamage = 300, Step = 5 }, -- flies the full Range through walls, carving, hitting each enemy once -- press again to recall; auto-recalls after AutoRecall s
			Flight = { Cooldown = 12, Spin = 0.4, Speed = 34, Seconds = 2.5, Radius = 12, Damage = 50, CarveRadius = 6, CarveDamage = 250 }, -- a continuous thrust along the camera heading (Accel studs/s^2 up to Speed)
			Strike = { Cooldown = 12, Range = 90, Delay = 0.7, Radius = 6, Damage = 90, CarveDamage = 300 },
			Storm = { Cooldown = 20, Seconds = 8, SpeedMult = 1.2, Range = 12, Tick = 0.5, Damage = 8 },
			Bifrost = { Range = 80, Delay = 1.0, Radius = 18, Damage = 220, StaggerSeconds = 1.5, CarveDamage = 800 },
		},
		Iron = {
			Name = "Iron Man", Slots = 1, Unlock = 3000, NoRifle = true, M1 = "Palm Laser", Hp = 140,
			Abilities = { "Core Laser", "Micro Missiles", "Repulsor Dash" }, Ult = "Hulkbuster", -- Hand Blasters became the M1 palm laser
			Palm = { Cooldown = 0.5, Damage = 14, Range = 150, Radius = 0.4 }, -- M1: 2 shots/s
			-- passive Flight: double-tap jump, fuel gauge, never destroys voxels (same feel as Doom's: shared client module Flight)
			Flight = { Speed = 55, Vertical = 38, Ceiling = 220, Accel = 5, DoubleTapSeconds = 0.3, Fuel = 100, Drain = 10, Regen = 22, RegenDelay = 1.5 },
			Laser = { Seconds = 2.5, Tick = 0.1, Damage = 13, ShieldMult = 2, Range = 120, Width = 2, Cooldown = 14, MoveMult = 0.5 }, -- ~130 dps, x2 vs the Energy Shield, pierces bots
			Missiles = { Cooldown = 14, Count = 6, Range = 90, Targets = 4, Speed = 55, Damage = 15, Interval = 0.08, Splash = 4, Spread = 1.2, Carve = 3.5, CarveDamage = 300 }, -- every missile breaks voxels where it bursts -- no lock: they fly straight and burst (Splash) where they land
			Dash = { Cooldown = 4, Speed = 170, Seconds = 0.3 }, -- instant top speed (~35 studs) along the move/look direction, quick brake
			-- Hulkbuster = a different kit (IronBuster.luau): M1 punch, 1 Chest Beam, 2 Siege Missiles, 3 Buster Clap, 4 Rocket Slam. When it ends (timer or armor
			-- gone) Iron Man throws the suit forward and it explodes where it lands.
			BusterM1 = "Buster Punch", BusterAbilities = { "Chest Beam", "Siege Missiles", "Buster Clap", "Rocket Slam" },
			Buster = {
				Seconds = 22, Armor = 500,
				Punch = { Cooldown = 0.7, Range = 10, Width = 10, Damage = { 50, 50, 85 }, ComboReset = 1.5, Carve = 6, CarveDamage = 500, StaggerSeconds = 0.6 },
				Beam = { Seconds = 3.5, Tick = 0.1, Damage = 30, ShieldMult = 2, Range = 160, Width = 7, Cooldown = 10, MoveMult = 0.3, Carve = 5, CarveDamage = 500, CarveStep = 10, CarveRange = 80 },
				Missiles = { Cooldown = 12, Count = 4, Interval = 0.25, Speed = 45, Range = 140, Damage = 60, Splash = 9, Carve = 7, CarveDamage = 600 },
				Clap = { Cooldown = 10, Range = 28, Width = 22, Damage = 60, StaggerSeconds = 1.2, Push = 55, Carve = 7, CarveDamage = 600, Step = 7 },
				Slam = { Cooldown = 14, Radius = 20, Damage = 70, Carve = 9, CarveDamage = 600, Slow = 0.6, SlowSeconds = 3, FlattenHp = 60 },
				Throw = { Distance = 45, Height = 14, Seconds = 1.3, Radius = 24, Damage = 160, Carve = 14, CarveDamage = 1500, StaggerSeconds = 1.5 },
			},
		},
	},

	-- Wave bots from the old design; kept for the AI fallback / tests, OFF by default.
	Doombot = {
		Hp = 50, Cap = 6, SpawnInterval = 10, AggroRange = 600, AttackRange = 5, AttackDamage = 10, AttackCooldown = 1.2,
		ConvertedHp = 65, Convert = 8, Rebuild = 12, -- GDD: seconds from elimination to Doombot, and from Doombot death to rebuild
		Gun = { Cooldown = 0.4, Damage = 8, Range = 80 }, -- hitscan shots, ~20 DPS chip, no voxel damage
		Dash = { Cooldown = 2, Speed = 55, Seconds = 0.15 },
		Hover = { MinHeight = 1, MaxHeight = 3, Height = 2, Speed = 14, Accel = 5 }, -- studs above the floor (raycast), toggled by a double-tap of jump
		XRay = { Seconds = 4, Cooldown = 18 },
		Heal = { Seconds = 4, HpPerSec = 10, ShieldPerSec = 15, Range = 12, Cooldown = 16, MaxOnDoom = 2 },
		WalkSpeed = 12, ThinkHz = 4, PerFrame = 10, RepathSeconds = 1.5, MaxPathJobs = 4,
		Color = Color3.fromRGB(190, 40, 40), FallbackSpawn = Vector3.new(0, 3, 150), -- courtyard; real hatches = Parts/Models tagged DoomHatches
	},

	-- Client feel (FOV is added on top of the default 70; shake values are camera degrees-ish)
	Feel = { FovSlide = 8, FovOverdrive = 14, FovFlight = 10, FovLerp = 7, ShakeBlast = 1.4, ShakeHurt = 0.5, ShakeLaser = 0.15, ShakeDecay = 7 },

	-- Solo-test opponents (placeholders)
	Bots = { SoldierCount = 3, KeepDistance = 40, ThinkHz = 4, DummyDoomScale = 2, AiSpreadMult = 10 },

	-- GDD 18 first-time experience (TutorialService): Doom-first match vs AI Soldier waves; the next wave lands when one bot is left.
	-- Prompts: seconds after Combat starts, Doom action name, text ({key} = the device's key); each shows once, never if already used.
	Tutorial = {
		Wave = 3, Waves = 2, PromptSeconds = 3,
		Prompts = {
			{ At = 10, Action = "Run", Text = "Hold {key} to Overdrive" },
			{ At = 25, Action = "Laser", Text = "Aim and hold {key}: Laser" },
			{ At = 45, Action = "Blast", Text = "Press {key} to Blast" },
			{ At = 65, Action = "Chains", Text = "Press {key} to Chain them" },
			{ At = 90, Action = "Shield", Text = "Press {key} for your Shield" },
			{ At = 100, Action = "XRay", Text = "Press {key} to see through walls" },
		},
	},
}
