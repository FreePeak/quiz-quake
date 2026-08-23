--!strict
-- Server bootstrap for QUIZ QUAKE.

local Players = game:GetService("Players")

local ServicesFolder = script.Parent:WaitForChild("services")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local RemotesService = require(ServicesFolder.RemotesService)
local QuizService = require(ServicesFolder.QuizService)
local Signal = require(Shared:WaitForChild("Signal"))

-- ------------------------------------------------------------------- init

RemotesService.Init()
QuizService.Init()

local announcements = Signal.new()

announcements:Connect(function(message)
	RemotesService.FireAll("Notify", nil :: any, message)
end)

QuizService.Announced:Connect(function(message)
	announcements:Fire(message)
end)

-- ------------------------------------------------------------- lifecycle

Players.PlayerAdded:Connect(function(player)
	QuizService.RegisterPlayer(player)
	RemotesService.Fire("RoundStateChanged", player, QuizService.StateFor(player))
end)

for _, player in Players:GetPlayers() do
	QuizService.RegisterPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	QuizService.UnregisterPlayer(player.UserId)
end)

-- ---------------------------------------------------------------- remotes

RemotesService.OnRequest("GetRoundState", function(_player)
	return QuizService.StateFor(nil)
end)

RemotesService.OnRequest("SubmitAnswer", function(player, chosenIndex)
	return QuizService.SubmitAnswer(player, chosenIndex)
end)

-- ----------------------------------------------------------------- start

QuizService.Start()

print("[QuizQuake] server initialized")
