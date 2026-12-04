--!strict
-- Requires every module under Services/, runs Init() on all, then Start() on all,
-- and drives Tick(dt) from one Heartbeat. A failing service is logged, not fatal.
local RunService = game:GetService("RunService")

local ServiceLoader = {}

function ServiceLoader.load(folder: Instance)
	local services: { [string]: any } = {}
	for _, child in folder:GetChildren() do
		local ok, svc = pcall(require, child)
		if ok then services[child.Name] = svc else warn("[ServiceLoader] require failed:", child.Name, svc) end
	end
	local function call(method: string)
		for name, svc in services do
			if type(svc) == "table" and type(svc[method]) == "function" then
				local ok, err = pcall(svc[method], svc)
				if not ok then warn("[ServiceLoader]", name .. "." .. method, "failed:", err) end
			end
		end
	end
	call("Init")
	call("Start")
	RunService.Heartbeat:Connect(function(dt: number)
		for name, svc in services do
			if type(svc) == "table" and type(svc.Tick) == "function" then
				local ok, err = pcall(svc.Tick, svc, dt)
				if not ok then warn("[ServiceLoader]", name .. ".Tick failed:", err) end
			end
		end
	end)
	return services
end

return ServiceLoader
