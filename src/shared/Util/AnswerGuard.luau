--!strict
-- AnswerGuard: the GUARD LAW — answers count only inside the open
-- window, one attempt per player per question, index strictly in
-- bounds. Pure functions so every rejection reason is testable.
--
-- Dependencies resolve through script.Parent in-game; headless test runners
-- call AnswerGuard.configure(GameConfig) first.

local AnswerGuard = {}

local Config = nil

function AnswerGuard.configure(config)
	Config = config
end

local function ensure()
	if not Config then
		Config = require(script.Parent.Parent.Config.GameConfig)
	end
end

export type Verdict = "ok" | "too_early" | "too_late" | "already_answered" | "out_of_bounds"

--- Should this answer attempt be accepted? `windowOpen` is the server's
--- phase gate; `attempted` tracks one-attempt-per-player.
function AnswerGuard.check(
	windowOpen: boolean,
	questionShownAt: number,
	nowSeconds: number,
	attempted: boolean,
	optionCount: number,
	chosenIndex: any
): (boolean, Verdict)
	ensure()
	if not windowOpen then
		return false, "too_early"
	end
	if nowSeconds - questionShownAt > Config.QuestionTimerSeconds then
		return false, "too_late"
	end
	if attempted then
		return false, "already_answered"
	end
	if type(chosenIndex) ~= "number" or chosenIndex % 1 ~= 0 or chosenIndex < 1 or chosenIndex > optionCount then
		return false, "out_of_bounds"
	end
	return true, "ok"
end

--- Shuffle option display order for a question at serve time. The
--- correct answer's DISPLAY index is returned separately — clients only
--- ever receive texts + that shuffled order, never which is right.
function AnswerGuard.shuffleOptions(options: { string }, correctIndex: number, rng: any): ({ string }, number)
	local order = {}
	for i = 1, #options do
		table.insert(order, i)
	end
	for i = #order, 2, -1 do
		local j = rng:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end

	local displayed: { string } = {}
	local newCorrectIndex = 1
	for displayPosition, sourceIndex in order do
		table.insert(displayed, options[sourceIndex])
		if sourceIndex == correctIndex then
			newCorrectIndex = displayPosition
		end
	end

	return displayed, newCorrectIndex
end

return AnswerGuard
