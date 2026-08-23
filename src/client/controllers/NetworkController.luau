--!strict
-- Client network layer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Signal = require(Shared:WaitForChild("Signal"))

local Network = {}

Network.RoundStateChanged = nil :: any
Network.QuestionShown = nil :: any
Network.QuestionReveal = nil :: any
Network.AnswerResult = nil :: any
Network.Notified = nil :: any

function Network.Init()
	Network.RoundStateChanged = Signal.new()
	Network.QuestionShown = Signal.new()
	Network.QuestionReveal = Signal.new()
	Network.AnswerResult = Signal.new()
	Network.Notified = Signal.new()

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes.RoundStateChanged.OnClientEvent:Connect(function(state)
		Network.RoundStateChanged:Fire(state)
	end)
	remotes.QuestionShown.OnClientEvent:Connect(function(category, text, options)
		Network.QuestionShown:Fire(category, text, options)
	end)
	remotes.QuestionReveal.OnClientEvent:Connect(function(correctIndex)
		Network.QuestionReveal:Fire(correctIndex)
	end)
	remotes.AnswerResult.OnClientEvent:Connect(function(wasCorrect, points, bonus, streakLevel)
		Network.AnswerResult:Fire(wasCorrect, points, bonus, streakLevel)
	end)
end

local function invoke(name: string, ...): any
	local remote = (ReplicatedStorage:FindFirstChild("Remotes") :: Folder):FindFirstChild(name)
	if not remote then
		return nil
	end
	return (remote :: any):InvokeServer(...)
end

function Network.GetRoundState(): any
	return invoke("GetRoundState")
end

--- Submit a 1-based option index (server guards window/attempt/bounds).
function Network.SubmitAnswer(index: number): any
	return invoke("SubmitAnswer", index)
end

return Network
