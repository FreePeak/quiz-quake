--!strict
-- Client bootstrap for QUIZ QUAKE.

local Network = require(script.controllers.NetworkController)
local UI = require(script.controllers.UIController)

Network.Init()
UI.Init(Network)

task.spawn(function()
	local state = Network.GetRoundState()
	if state then
		UI.refreshState(state)
	end
end)

print("[QuizQuake] client initialized")
