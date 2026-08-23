--!strict
-- QuizRotation, QuizScore, AnswerGuard, QuestionBank specs. Headline
-- properties: the Kahoot speed law is exact (2s of 30s => 967; sub-0.5s
-- always max; 50% floor), streak bonuses are ADDITIVE + capped (the
-- multiplicative-streak board-breaker can't recur), rotation bags are
-- permutations across seeds, and the guard rejects early/late/double/
-- out-of-bounds answers with distinct reasons.

return function(describe, it, expect, req)
	local GameConfig = req("Config/GameConfig")
	local QuestionBank = req("Config/QuestionBank")
	local QuizRotation = req("Util/QuizRotation")
	local QuizScore = req("Util/QuizScore")
	local AnswerGuard = req("Util/AnswerGuard")

	describe("QuestionBank (craft laws)", function()
		it("every question has four options and a valid source key", function()
			for _, q in QuestionBank.questions do
				expect(#q.options == 4).to.equal(true)
				expect(q.correctIndex >= 1 and q.correctIndex <= 4).to.equal(true)
				expect(#q.text > 0).to.equal(true)
				expect(#q.category > 0).to.equal(true)
			end
		end)

		it("difficulty curve exists: easy, medium AND hard present", function()
			local seen = {}
			for _, q in QuestionBank.questions do
				seen[q.difficulty] = true
			end
			expect(seen[1] ~= nil and seen[2] ~= nil and seen[3] ~= nil).to.equal(true)
		end)

		it("ids are unique", function()
			expect(#QuestionBank.questions > 0).to.equal(true)
			local seen = {}
			for _, q in QuestionBank.questions do
				expect(seen[q.id] == nil).to.equal(true)
				seen[q.id] = true
			end
		end)
	end)

	describe("QuizScore (speed + streak laws)", function()
		it("matches the Kahoot reference calculation exactly", function()
			-- 2s into a 30s timer: 2/30=0.0667 -> /2 -> 1-x -> 0.9667*1000.
			expect(QuizScore.pointsFor(2, 30)).to.equal(math.floor(1000 * 0.9666666 + 0.5))
		end)

		it("sub-half-second answers ALWAYS score maximum", function()
			expect(QuizScore.pointsFor(0, GameConfig.QuestionTimerSeconds)).to.equal(GameConfig.MaxPoints)
			expect(QuizScore.pointsFor(0.5, GameConfig.QuestionTimerSeconds)).to.equal(GameConfig.MaxPoints)
			expect(QuizScore.pointsFor(-1, 30)).to.equal(GameConfig.MaxPoints) -- server clock skew safe
		end)

		it("decays monotonically and floors at 50%", function()
			local previous = math.huge
			for ms = 600, GameConfig.QuestionTimerSeconds * 1000, 100 do
				local points = QuizScore.pointsFor(ms / 1000, GameConfig.QuestionTimerSeconds)
				expect(points < previous).to.equal(true)
				previous = points
			end
			expect(previous >= QuizScore.floorPoints()).to.equal(true)
			-- Buzzer-beater still earns half.
			expect(QuizScore.pointsFor(GameConfig.QuestionTimerSeconds, GameConfig.QuestionTimerSeconds))
				.to.equal(QuizScore.floorPoints())
			-- Past-the-buzzer clamps to the floor too.
			expect(QuizScore.pointsFor(999, GameConfig.QuestionTimerSeconds)).to.equal(QuizScore.floorPoints())
		end)

		it("streak bonuses are additive, monotone, and CAPPED", function()
			local previous = -1
			for level = 1, QuizScore.streakCap() do
				local bonus = QuizScore.streakBonus(level)
				expect(bonus >= previous).to.equal(true)
				previous = bonus
			end
			-- Beyond the table: capped at the last entry.
			expect(QuizScore.streakBonus(QuizScore.streakCap() + 10))
				.to.equal(QuizScore.streakBonus(QuizScore.streakCap()))
			expect(QuizScore.streakBonus(0)).to.equal(0)

			-- The cap keeps a 20-correct player catchable by an equally
			-- accurate rival — total bonus <= cap * correctCount.
			local maxPerQuestion = QuizScore.streakBonus(QuizScore.streakCap())
			expect(maxPerQuestion <= GameConfig.MaxPoints / 2).to.equal(true)
		end)

		it("ranks by total desc with accuracy then name tiebreaks", function()
			local board = QuizScore.rankBoard({
				{ name = "b", total = 500, correctCount = 5 },
				{ name = "c", total = 500, correctCount = 5 },
				{ name = "a", total = 500, correctCount = 6 },
				{ name = "z", total = 900, correctCount = 1 },
			})
			expect(board[1].name).to.equal("z")
			expect(board[2].name).to.equal("a")
			expect(board[3].name).to.equal("b")
			expect(board[4].name).to.equal("c")
		end)
	end)

	describe("QuizRotation (rotation law)", function()
		it("a full pass is a permutation of the bank, across 40 seeds", function()
			for seed = 1, 40 do
				local bagState = QuizRotation.newBag(QuestionBank.questions, Random.new(seed))
				local drawnIds = {}
				for _ = 1, #QuestionBank.questions do
					local q = QuizRotation.draw(bagState, Random.new(seed))
					table.insert(drawnIds, q.id)
				end
				expect(#drawnIds).to.equal(#QuestionBank.questions)
				expect(QuizRotation.windowIsPermutation(drawnIds, QuestionBank.questions)).to.equal(true)
			end
		end)

		it("refills after exhaustion without breaking permutation property", function()
			local seedRng = Random.new(7)
			local bagState = QuizRotation.newBag(QuestionBank.questions, seedRng)
			for _ = 1, #QuestionBank.questions do
				QuizRotation.draw(bagState, seedRng)
			end
			local secondPass = {}
			for _ = 1, #QuestionBank.questions do
				local q = QuizRotation.draw(bagState, seedRng)
				table.insert(secondPass, q.id)
			end
			expect(QuizRotation.windowIsPermutation(secondPass, QuestionBank.questions)).to.equal(true)
		end)

		it("is deterministic per seed", function()
			local function sequence(seed: number): string
				local rng = Random.new(seed)
				local bagState = QuizRotation.newBag(QuestionBank.questions, rng)
				local ids = {}
				for _ = 1, 8 do
					table.insert(ids, QuizRotation.draw(bagState, rng).id)
				end
				return table.concat(ids, "|")
			end
			expect(sequence(11)).to.equal(sequence(11))
		end)
	end)

	describe("AnswerGuard (guard law)", function()
		it("rejects closed windows as too_early", function()
			local ok, verdict = AnswerGuard.check(false, os.clock(), os.clock(), false, 4, 1)
			expect(ok).to.equal(false)
			expect(verdict).to.equal("too_early")
		end)

		it("rejects late answers distinctly from early ones", function()
			local now = os.clock()
			local okLate, verdictLate =
				AnswerGuard.check(true, now - GameConfig.QuestionTimerSeconds - 0.01, now, false, 4, 1)
			expect(okLate).to.equal(false)
			expect(verdictLate).to.equal("too_late")

			local okOpen, verdictOpen = AnswerGuard.check(true, now - 1, now, false, 4, 1)
			expect(okOpen).to.equal(true)
			expect(verdictOpen).to.equal("ok")
		end)

		it("enforces one attempt per player per question", function()
			local ok, verdict = AnswerGuard.check(true, os.clock(), os.clock(), true, 4, 1)
			expect(ok).to.equal(false)
			expect(verdict).to.equal("already_answered")
		end)

		it("bounds-checks indices strictly (no zero, no fractional, no overflow)", function()
			local okLow = AnswerGuard.check(true, os.clock(), os.clock(), false, 4, 0)
			local okFrac = AnswerGuard.check(true, os.clock(), os.clock(), false, 4, 2.5)
			local okHigh = AnswerGuard.check(true, os.clock(), os.clock(), false, 4, 5)
			local okType = AnswerGuard.check(true, os.clock(), os.clock(), false, 4, "2")
			expect(okLow).to.equal(false)
			expect(okFrac).to.equal(false)
			expect(okHigh).to.equal(false)
			expect(okType).to.equal(false)
		end)

		it("shuffles option order while keeping exactly one correct index", function()
			for seed = 1, 40 do
				local rng = Random.new(seed)
				local displayed, newCorrect =
					AnswerGuard.shuffleOptions({ "A", "B", "C", "D" }, 2, rng)
				expect(#displayed == 4).to.equal(true)
				expect(newCorrect >= 1 and newCorrect <= 4).to.equal(true)
				expect(displayed[newCorrect]).to.equal("B")

				-- Same multiset in and out.
				local counts = {}
				for _, letter in displayed do
					counts[letter] = (counts[letter] or 0) + 1
				end
				expect(counts.A == 1 and counts.B == 1 and counts.C == 1 and counts.D == 1).to.equal(true)
			end

			-- Identity case: single-option lists are stable.
			local single, idx = AnswerGuard.shuffleOptions({ "only" }, 1, Random.new(1))
			expect(single[1]).to.equal("only")
			expect(idx).to.equal(1)
		end)
	end)
end
