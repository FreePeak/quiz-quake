--!strict
-- Creates and owns all remotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local remoteNames = {
	RoundStateChanged = "RemoteEvent", -- phase + timing + board
	QuestionShown = "RemoteEvent", -- texts ONLY, never which is correct
	AnswerResult = "RemoteEvent", -- per-player verdict after their answer
	QuestionReveal = "RemoteEvent", -- correct index at reveal time
	Notify = "RemoteEvent",
	GetRoundState = "RemoteFunction",
	SubmitAnswer = "RemoteFunction",
}

local container

function Remotes.Init()
	container = Instance.new("Folder")
	container.Name = "Remotes"
	for name, className in remoteNames do
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = container
	end
	container.Parent = ReplicatedStorage
end

function Remotes.Fire(name: string, player: Player, ...)
	local remote = container:FindFirstChild(name)
	if remote then
		(remote :: any):FireClient(player, ...)
	end
end

function Remotes.FireAll(name: string, ...)
	local remote = container:FindFirstChild(name)
	if remote then
		(remote :: any):FireAllClients(...)
	end
end

function Remotes.OnRequest(name: string, handler: (player: Player, ...any) -> any)
	local remote = container:FindFirstChild(name)
	if remote then
		(remote :: any).OnServerInvoke = handler
	end
end

return Remotes
