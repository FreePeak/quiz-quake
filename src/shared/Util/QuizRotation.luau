--!strict
-- QuizRotation: shuffle-bag question rotation with the ROTATION LAW —
-- a seeded bag never repeats a question until the whole pool is
-- exhausted; every full pass is a permutation of the bank.
--
-- Dependencies resolve through script.Parent in-game; headless test runners
-- call QuizRotation.configure(GameConfig) first.

local QuizRotation = {}

local Config = nil

function QuizRotation.configure(config)
	Config = config
end

local function ensure()
	if not Config then
		Config = require(script.Parent.Parent.Config.GameConfig)
	end
end

--- Fisher-Yates on a copy.
function QuizRotation.shuffled(pool: { any }, rng: any): { any }
	local bag = {}
	for _, item in pool do
		table.insert(bag, item)
	end
	for i = #bag, 2, -1 do
		local j = rng:NextInteger(1, i)
		bag[i], bag[j] = bag[j], bag[i]
	end
	return bag
end

export type BagState = {
	pool: { any },
	remaining: { any },
}

--- Fresh seeded bag over a question pool.
function QuizRotation.newBag(pool: { any }, rng: any): BagState
	return {
		pool = pool,
		remaining = QuizRotation.shuffled(pool, rng),
	}
end

--- Draw the next question; refills (reshuffled) when exhausted.
function QuizRotation.draw(state: BagState, rng: any): any
	if #state.remaining == 0 then
		state.remaining = QuizRotation.shuffled(state.pool, rng)
	end
	return table.remove(state.remaining) :: any
end

--- Audit: a drawn window of pool-size length is a permutation of the pool
--- (no duplicates, full cover).
function QuizRotation.windowIsPermutation(drawnIds: { string }, pool: { any }): boolean
	if #drawnIds ~= #pool then
		return false
	end
	local seen = {}
	for _, id in drawnIds do
		if seen[id] then
			return false
		end
		seen[id] = true
	end
	for _, q in pool do
		if not seen[q.id] then
			return false
		end
	end
	return true
end

return QuizRotation
