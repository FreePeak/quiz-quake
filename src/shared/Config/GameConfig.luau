--!strict
-- Tuning knobs for QUIZ QUAKE.
--
-- CONTRACTS encoded here and property-tested in specs:
-- 1. Speed law (Kahoot): points = floor(MaxPoints * (1 - ((t / timer)
--    ) / 2)). Sub-QuickAnswerSeconds responses ALWAYS score max; the
--    decay floors at 50% — a correct last-millisecond answer still
--    earns half.
-- 2. Streak law: bonuses are ADDITIVE and capped (multiplicative streaks
--    broke Kahoot's boards — losers could never climb back). Bonus
--    table is monotone non-decreasing up to StreakBonusCap.
-- 3. Rotation law: seeded shuffle-bag never repeats a question until
--    the whole pool is exhausted; every full pass is a permutation.
-- 4. Guard law: answers count only inside the open window, one attempt
--    per player per question, index strictly in bounds.

local GameConfig = {
	-- Round shape
	QuestionTimerSeconds = 15,
	RevealSeconds = 4,
	IntermissionSeconds = 6,
	QuestionsPerRound = 10,

	-- Scoring
	MaxPoints = 1000,
	QuickAnswerSeconds = 0.5, -- at or under this => always max points

	-- Streak bonuses (ADDITIVE, indexed by current streak level;
	-- level 1 = first correct answer in the run)
	StreakBonuses = { 0, 100, 200, 300, 400, 500 },
}

export type GameConfigType = typeof(GameConfig)

return GameConfig
