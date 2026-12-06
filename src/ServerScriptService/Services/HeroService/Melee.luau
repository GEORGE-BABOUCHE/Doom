--!strict
-- Shared M1: a combo of box swings in front of the hero (cooldown "M", combo resets after ComboReset). Used by every hero's m1.
-- cfg = { Cooldown, Range, Width, Damage = { combo hits... }, ComboReset }. hitFn(model, damage) lets a hero route the damage through
-- its own rules (Rage, static charge); the default damages and shows the hit marker. Returns (hit models, combo step) or nil on cooldown.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local EasyCast = require(ReplicatedStorage.Packages.EasyCast)
local CombatService = require(script.Parent.Parent.CombatService)

local Melee = {}

function Melee.swing(ctx, cfg: any, aim: Vector3, mult: number?, hitFn: ((Model, number) -> ())?): ({ Model }?, number?)
	if ctx.onCd("M") then return nil end
	ctx.startCd("M", cfg.Cooldown)
	local st, t = ctx.st, os.clock()
	st.combo = if t - (st.lastM or -1e9) > cfg.ComboReset then 1 else (st.combo or 0) % #cfg.Damage + 1
	st.lastM = t
	local flat = Vector3.new(aim.X, 0, aim.Z)
	flat = if flat.Magnitude < 1e-3 then ctx.root.CFrame.LookVector else flat.Unit
	local cf = CFrame.lookAt(ctx.root.Position, ctx.root.Position + flat) * CFrame.new(0, 0, -cfg.Range / 2)
	local dmg = cfg.Damage[st.combo] * (mult or 1)
	local hits = EasyCast.modelsOf(EasyCast:overlapBox(cf, Vector3.new(cfg.Width, 6, cfg.Range), { overlap = EasyCast.overlapParams(nil, { ctx.ch }) }), ctx.enemy)
	for _, m in hits do
		if hitFn then hitFn(m, cfg.Damage[st.combo]) else
			CombatService.damage(m, dmg, ctx.player or ctx.ch)
			ctx.hitMark()
		end
	end
	local flash = Instance.new("Part") -- swing flash (visual)
	flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CanTouch, flash.Material = true, false, false, false, Enum.Material.ForceField
	flash.Size, flash.CFrame, flash.Color, flash.Transparency = Vector3.new(cfg.Width, 4, cfg.Range), cf, Color3.new(1, 1, 1), 0.5
	flash:SetAttribute("Fx", "Swing")
	flash.Parent = workspace
	TweenService:Create(flash, TweenInfo.new(0.15), { Transparency = 1 }):Play()
	Debris:AddItem(flash, 0.2)
	return hits, st.combo
end

return Melee
