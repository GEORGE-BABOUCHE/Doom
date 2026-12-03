local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Instancer = require(ReplicatedStorage.Packages.Instancer)
local VfxManager = {}
VfxManager.Actives = {}
VfxManager.Saved = {}

function VfxManager.Play(objects: { { Emitter: ParticleEmitter, Count: number } })
	for _, object in ipairs(objects) do
		object.Emitter:Emit(object.Count)
	end
end

function VfxManager:Save(name: string, fn: (...any) -> (...any) -> ())
	self.Saved[name] = fn
end

function VfxManager:Load(name: string, ...)
	self.Actives[name] = self.Saved[name](...)
end

function VfxManager:Remove(name: string)
	self.Actives[name] = nil
end

--Exemple
VfxManager:Save("Dodge", function(Hrp: BasePart, side: string, duration: number)
	local att0 = Instancer.new("Attachment")({
		properties = {
			Name = "att0",
			Parent = Hrp,
		},
	})
	local att1 = Instancer.new("Attachment")({
		properties = {
			Name = "att1",
			Parent = Hrp,
			Position = if side == "left" then Vector3.new(-1, 0, 0) else Vector3.new(1, 0, 0),
		},
	})

	local att2 = Instancer.new("Attachment")({
		properties = {
			Name = "att2",
			Parent = Hrp,
			Position = Vector3.new(0,1,0),
		},
	})
	local att3 = Instancer.new("Attachment")({
		properties = {
			Name = "att3",
			Parent = Hrp,
			Position = att1.Position + Vector3.yAxis,
		},
	})

	local att4 = Instancer.new("Attachment")({
		properties = {
			Name = "att4",
			Parent = Hrp,
			Position = Vector3.new(0, -1, 0),
		},
	})
	local att5 = Instancer.new("Attachment")({
		properties = {
			Name = "att5",
			Parent = Hrp,
			Position = att1.Position - Vector3.yAxis,
		},
	})


	local trail: Trail = Instancer.new("Trail")({
		properties = {
			Parent = Hrp,
			Attachment0 = att0,
			Attachment1 = att1,
			FaceCamera = true,
			Lifetime = 0.2,
			Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.2),
					NumberSequenceKeypoint.new(1, 1)
				}),
			WidthScale = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(1, 0)
				}),

		},
	})
	local trail2: Trail = Instancer.new("Trail")({
		properties = {
			Parent = Hrp,
			Attachment0 = att2,
			Attachment1 = att3,
			FaceCamera = true,
			Lifetime = 0.2,
			Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.2),
					NumberSequenceKeypoint.new(1, 1)
				}),
			WidthScale = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(1, 0)
				}),
		},
	})
	local trail3: Trail = Instancer.new("Trail")({
		properties = {
			Parent = Hrp,
			Attachment0 = att4,
			Attachment1 = att5,
			FaceCamera = true,
			Lifetime = 0.2,
			Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.2),
					NumberSequenceKeypoint.new(1, 1)
				}),
			WidthScale = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(1, 0)
				}),
		},
	})
	task.delay(duration, function()
	    trail.Lifetime = 0.1
	    trail2.Lifetime = 0.1
	    trail3.Lifetime = 0.1
		task.wait(0.2)
		trail:Destroy()
		trail2:Destroy()
		trail3:Destroy()
		att0:Destroy()
		att1:Destroy()
		att2:Destroy()
		att3:Destroy()
		att4:Destroy()
		att5:Destroy()

	end)
end)

return VfxManager
