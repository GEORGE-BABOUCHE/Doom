--!strict

local RunService = game:GetService("RunService")

-- These `typeof(require(...))` calls are TYPE-LEVEL only.
-- Luau's type checker resolves them statically; they don't run at runtime.
type ReplicaClient = typeof(require(script.ReplicaClient))
type ReplicaServer = typeof(require(script.ReplicaServer))

local Replica = {
	Client = (if RunService:IsClient() then require(script.ReplicaClient) else nil) :: ReplicaClient,
	Server = (if RunService:IsServer() then require(script.ReplicaServer) else nil) :: ReplicaServer,
}

return Replica 