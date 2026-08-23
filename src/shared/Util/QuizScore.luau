--!strict
-- QuizScore: the Kahoot speed law + additive streak bonuses.
--
-- CONTRACTS:
-- - Speed: points = floor(MaxPoints * (1 - ((t / timer) / 2))).
--   Sub-QuickAnswerSeconds => ALWAYS max. The decay floors at 50% —
--   a last-millisecond correct answer still earns half.
-- - Streaks are ADDITIVE and capped (Kahoot's multiplicative streaks
--   broke their boards); the bonus table is monotone non-decreasing.
--
-- Dependencies resolve through script.Parent in-game; headless test runners
-- call QuizScore.configure(GameConfig) first.

local QuizScore = {}

local Config = nil

function QuizScore.configure(config)
	Config = config
end

local function ensure()
	if not Config then
		Config = require(script.Parent.Parent.Config.GameConfig)
	end
end

--- Points for a correct answer after `responseSeconds` in a
--- `timerSeconds` window.
function QuizScore.pointsFor(responseSeconds: number, timerSeconds: number): number
	ensure()
	if responseSeconds <= Config.QuickAnswerSeconds or timerSeconds <= 0 then
		return Config.MaxPoints
	end

	local fraction = responseSeconds / timerSeconds
	if fraction >= 1 then
		fraction = 1 -- answered at the buzzer still counts as the floor case
	end
	local multiplier = 1 - fraction / 2
	return math.floor(Config.MaxPoints * multiplier + 0.5)
end

--- Minimum possible award for any correct answer (the 50% floor).
function QuizScore.floorPoints(): number
	ensure()
	return math.floor(Config.MaxPoints * 0.5 + 0.5)
end

--- Additive streak bonus for a run level (1-indexed). Beyond the table,
--- capped at its last entry.
function QuizScore.streakBonus(streakLevel: number): number
	ensure()
	if streakLevel <= 0 then
		return 0
	end
	if streakLevel > #Config.StreakBonuses then
		streakLevel = #Config.StreakBonuses
	end
	return Config.StreakBonuses[streakLevel]
end

--- Streak cap for audits and UI ("streak x3!").
function QuizScore.streakCap(): number
	ensure()
	return #Config.StreakBonuses
end

--- Rank board: total desc, correctCount desc tiebreak, name asc last.
function QuizScore.rankBoard(board: { any }): { any }
	local sorted = {}
	for _, entry in board do
		table.insert(sorted, entry)
	end
	table.sort(sorted, function(a, b)
		if (a.total or 0) ~= (b.total or 0) then
			return (a.total or 0) > (b.total or 0)
		end
		if (a.correctCount or 0) ~= (b.correctCount or 0) then
			return (a.correctCount or 0) > (b.correctCount or 0)
		end
		return a.name < b.name
	end)
	return sorted
end

return QuizScore
