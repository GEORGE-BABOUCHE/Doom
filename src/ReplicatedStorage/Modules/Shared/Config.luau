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
		Explosive = { Damage = 90, Radius = 10, Charges = 2, Recharge = 18, Fuse = 1.4, Speed = 70, GravityScale = 0.25 }, -- fuse/speed/gravity placeholders
	},

	Doom = {
		Hp = 10000, -- placeholder (user: decided by playtesting). 3 soldiers can do ~380 DPS at perfect aim, so 5000 melts.
		WalkSpeed = 16, -- placeholder
		Scale = 2, -- placeholder size
		Punch = { Damage = { 30, 30, 45 }, Swing = 0.5, Range = 9, ConeDeg = 70, ComboReset = 1.2 }, -- range/cone/reset placeholders
		Laser = { Damage = 18, Tick = 0.2, Duration = 3.5, Cooldown = 14, Range = 220, TurnDegPerSec = 45, MoveMult = 0.35, Bleed = "Severe", CarveRadius = 4, CarveDamage = 150 }, -- turn rate/range/carve placeholders
		Blast = { Inner = 65, Outer = 35, InnerRadius = 12, OuterRadius = 26, Cooldown = 16, Bleed = "Moderate" }, -- radii placeholders
		Fuel = { Max = 100, OverdriveDrain = 12, FlightDrain = 20, RegenDelay = 1.5, RegenWalk = 14, RegenStill = 22 }, -- GDD
		Overdrive = { Speed = 46, DestroyRadius = 8, DestroyDamage = 1000 }, -- speed/radius/damage placeholders
		Flight = { Speed = 55, Vertical = 38, Ceiling = 220, DestroyRadius = 8, Accel = 5, DoubleTapSeconds = 0.3 }, -- GDD ceiling ~220; speeds placeholders
		Shield = { Capacity = 450, Cooldown = 18 }, -- GDD (capacity scales with 3+ heroes later)
		-- Chains STUN: the target is rooted to the ground (no move, no jump, abilities blocked) until the chain breaks (Hp, chipped by
		-- rifle shots) or StunSeconds pass. Range/cone/stun time are placeholders.
		Chains = { Range = 70, ConeDeg = 14, Hp = 80, Cooldown = 15, StunSeconds = 3, Bleed = "Moderate" },
		XRay = { Duration = 6, Cooldown = 16 }, -- GDD
		Overload = { Max = 100, Duration = 15, DamageMult = 1.3, BlastRadiusMult = 1.25, FuelDrainMult = 0.7, GainSoldier = 2, GainHero = 4, GainElimination = 15, GainVoxelCluster = 1, GainDoombot = 1 }, -- GDD
	},

	-- GDD 6: drain per second and auto-clot seconds. Drain uses the midpoint of the GDD range.
	Bleed = {
		Light = { Drain = 1.5, Clot = 8 },
		Moderate = { Drain = 3.5, Clot = 15 },
		Severe = { Drain = 7, Clot = 25 },
	},
	-- GDD 6 effects; the multipliers are placeholders.
	Injury = {
		Arm = { SpreadMult = 2.0, ReloadMult = 1.5 },
		Leg = { SpeedMult = 0.6, SlideCooldownMult = 1.5 },
	},

	Voxel = {
		WallHp = 100,
		Size = 4, -- GDD: 4x4x4 studs minimum
		BudgetMs = 4, -- max server ms/frame spent removing voxels
		VoidY = -50, -- GDD: 20 studs below the lowest walkable floor (set per map)
		DebugBlast = { Radius = 12, Damage = 150 }, -- press G in Studio to blast where you aim
		TestCastle = true, -- placeholder arena; turn off once a real map is tagged "Destructible"
		Debris = { Max = 70, PerCell = 3, Life = 4.5, MaxDist = 200 }, -- GDD: 60-80 chunks, fade 4-5 s
	},

	Round = {
		MinPlayers = 1, -- 1 = solo testing (see AdminPanel)
		PrepSeconds = 20, -- placeholder
		CombatSeconds = 300, -- placeholder; GDD payout assumes ~5 minute matches. Expiry = draw until defined.
		ConclusionSeconds = 10,
		RewardsSeconds = 5,
		DoomSpawn = Vector3.new(0, 5, -125),
		SurvivorSpawn = Vector3.new(0, 5, -34),
		RespawnDelay = 3, -- outside Combat only
	},

	Combat = { MaxOriginDrift = 10 }, -- studs between claimed and server position

	-- Wave bots from the old design; kept for the AI fallback / tests, OFF by default.
	Doombot = {
		Hp = 50, Cap = 6, SpawnInterval = 10, AggroRange = 150, AttackRange = 5, AttackDamage = 10, AttackCooldown = 1.2,
		WalkSpeed = 12, ThinkHz = 4, PerFrame = 10, RepathSeconds = 1.5, MaxPathJobs = 4,
		Color = Color3.fromRGB(190, 40, 40), FallbackSpawn = Vector3.new(0, 5, -140),
	},

	-- Client feel (FOV is added on top of the default 70; shake values are camera degrees-ish)
	Feel = { FovSlide = 8, FovOverdrive = 14, FovFlight = 10, FovLerp = 7, ShakeBlast = 1.4, ShakeHurt = 0.5, ShakeLaser = 0.15, ShakeDecay = 7 },

	-- Solo-test opponents (placeholders)
	Bots = { SoldierCount = 3, KeepDistance = 40, ThinkHz = 4, DummyDoomScale = 2, AiSpreadMult = 10 },
}
