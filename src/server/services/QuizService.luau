--!strict
-- QuizService: the round state machine — intermission → question →
-- reveal. All rules are server-authoritative through the pure modules:
-- seeded shuffle-bag rotation (QuizRotation), window/attempt/bounds
-- guarding (AnswerGuard), Kahoot speed scoring + capped additive
-- streaks (QuizScore). Option texts cross the wire UNMARKED; the
-- correct index only goes out at reveal.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local QuestionBank = require(Shared.Config.QuestionBank)
local AnswerGuard = require(Shared.Util.AnswerGuard)
local QuizRotation = require(Shared.Util.QuizRotation)
local QuizScore = require(Shared.Util.QuizScore)

local RemotesService = require(script.Parent.RemotesService)

local QuizService = {}

type Phase = "intermission" | "question" | "reveal"

local phase: Phase = "intermission"
local phaseEndsAt = 0
local questionNumber = 0

-- userId -> player state (server-only)
local playersState: { [number]: any } = {}

local bag: any = nil
local currentQuestion: any = nil
local displayOptions: { string } = {}
local correctDisplayIndex = 1
local questionShownAt = 0

--- Server-validated answer submission.
function QuizService.SubmitAnswer(player: Player, chosenIndex: any): (boolean, string, any)
	local state = playersState[player.UserId]
	if not state then
		return false, "not_registered", nil
	end

	local openWindow = phase == "question"
	local accepted, verdict =
		AnswerGuard.check(openWindow, questionShownAt, os.clock(), state.answeredThisQuestion, #displayOptions, chosenIndex)

	if not accepted then
		-- One attempt per player even on rejected attempts? No — invalid
		-- submissions (out of bounds / too early) don't burn your shot;
		-- only a REAL answered submission does.
		if verdict == "already_answered" then
			return true, "already_answered", nil
		end
		return false, verdict, nil
	end

	state.answeredThisQuestion = true
	state.lastAnswerAt = os.clock()

	if chosenIndex == correctDisplayIndex then
		state.correctCount += 1
		state.streakLevel += 1

		local responseSeconds = math.max(0, state.lastAnswerAt - questionShownAt)
		local points = QuizScore.pointsFor(responseSeconds, GameConfig.QuestionTimerSeconds)
		local bonus = QuizScore.streakBonus(state.streakLevel)
		state.total += points + bonus

		RemotesService.Fire(
			"AnswerResult",
			player,
			true,
			points,
			bonus,
			state.streakLevel
		)
		return true, "correct", { points = points, bonus = bonus }
	end

	state.streakLevel = 0 -- streak resets on wrong answers
	RemotesService.Fire("AnswerResult", player, false, 0, 0, 0)
	return true, "wrong", nil
end

--- Start the next question from the rotation bag.
local function startNextQuestion()
	currentQuestion = QuizRotation.draw(bag, Random.new(questionNumber * 104729 + 7))
	displayOptions, correctDisplayIndex =
		AnswerGuard.shuffleOptions(currentQuestion.options, currentQuestion.correctIndex, Random.new(questionNumber * 31 + 5))

	for _, state in playersState do
		state.answeredThisQuestion = false
	end

	phase = "question"
	questionShownAt = os.clock()
	phaseEndsAt = questionShownAt + GameConfig.QuestionTimerSeconds
	questionNumber += 1

	-- GUARD LAW in action: texts WITHOUT the answer key.
	RemotesService.FireAll("QuestionShown", currentQuestion.category, currentQuestion.text, displayOptions)
end

function QuizService.RegisterPlayer(player: Player)
	playersState[player.UserId] = {
		player = player,
		total = 0,
		correctCount = 0,
		streakLevel = 0,
		answeredThisQuestion = false,
		lastAnswerAt = 0,
	}
end

function QuizService.UnregisterPlayer(userId: number)
	playersState[userId] = nil
end

function QuizService.Board(): { any }
	local board = {}
	for _, state in playersState do
		table.insert(board, {
			name = state.player.Name,
			total = state.total,
			correctCount = state.correctCount,
			streak = state.streakLevel,
		})
	end
	return QuizScore.rankBoard(board)
end

function QuizService.StateFor(_player: Player?)
	return {
		phase = phase,
		questionNumber = questionNumber,
		secondsLeft = math.max(0, math.ceil(phaseEndsAt - os.clock())),
		board = QuizService.Board(),
	}
end

function QuizService.Init()
	QuizService.Announced = Instance.new("BindableEvent")
	bag = QuizRotation.newBag(QuestionBank.questions, Random.new(20260824))
end

function QuizService.Start()
	task.spawn(function()
		while true do
			task.wait(0.25)

			local playerCount = 0
			for _ in playersState do
				playerCount += 1
			end

			if phase == "intermission" and os.clock() >= phaseEndsAt then
				if playerCount < 1 then
					phaseEndsAt = os.clock() + 3
					continue
				end
				startNextQuestion()

			elseif phase == "question" and os.clock() >= phaseEndsAt then
				-- Reveal: now — and ONLY now — the key crosses the wire.
				RemotesService.FireAll("QuestionReveal", correctDisplayIndex)
				RemotesService.FireAll("RoundStateChanged", QuizService.StateFor(nil))
				phase = "reveal"
				phaseEndsAt = os.clock() + GameConfig.RevealSeconds

			elseif phase == "reveal" and os.clock() >= phaseEndsAt then
				RemotesService.FireAll("RoundStateChanged", QuizService.StateFor(nil))
				phase = "intermission"
				phaseEndsAt = os.clock() + GameConfig.IntermissionSeconds
			end
		end
	end)
end

return QuizService
