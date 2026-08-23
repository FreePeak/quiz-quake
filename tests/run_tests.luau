--!strict
-- Headless test runner for lune.
-- Loads shared modules and spec files through a custom loader that injects
-- Roblox datatype globals plus shims. Executes all *.spec.luau files.

local fs = require("@lune/fs")
local process = require("@lune/process")
local luauTask = require("@lune/task")
local roblox = require("@lune/roblox")

local injected = {
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
	Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame,
	Random = require("./shims/luau_random"),
	task = luauTask,
}

--- Load Luau source with Roblox globals bound as chunk-level locals.
--- Executes the chunk immediately and returns whatever it returns (a module
--- table or a spec factory).
local function loadChunk(source: string, chunkName: string)
	local prelude = "local Color3, Enum, Vector3, CFrame, Random, task = ...\n"
	local fn = assert(loadstring(prelude .. source, "@" .. chunkName))
	return fn(
		injected.Color3,
		injected.Enum,
		injected.Vector3,
		injected.CFrame,
		injected.Random,
		injected.task
	)
end

-- Shared module cache keyed by logical name ("Util/GrowthMath").
local modules = {}

--- Require a shared module by logical name under src/shared/.
local function req(name: string): any
	if modules[name] ~= nil then
		local value = modules[name]
		if value == false then
			error("[test-runner] circular require of " .. name)
		end
		if value == nil then
			error("[test-runner] unknown module: " .. name)
		end
		return value
	end
	local path = ("src/shared/%s.luau"):format(name)
	if not fs.isFile(path) then
		error("[test-runner] unknown module: " .. name)
	end
	modules[name] = false -- recursion guard
	local value = loadChunk(fs.readFile(path), path)
	modules[name] = value or false
	return value
end

-- ------------------------------------------------------------- harness

-- Wire pure-logic modules for headless use (in-game they self-resolve via
-- script.Parent navigation).
local gameConfig = req("Config/GameConfig")
req("Util/QuizRotation").configure(gameConfig)
req("Util/QuizScore").configure(gameConfig)
req("Util/AnswerGuard").configure(gameConfig)

local passed = 0
local failed = 0
local failures: { string } = {}
local currentSuite = "-"

local function runTest(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		table.insert(failures, ("%s > %s\n    %s"):format(currentSuite, name, tostring(err)))
		print("  [FAIL] " .. name)
	end
end

local function describe(suiteName: string, body: () -> ())
	currentSuite = suiteName
	print("-- " .. suiteName)
	body()
end

local function it(testName: string, fn: () -> ())
	runTest(testName, fn)
end

local function fail(message: string)
	error(message, 3)
end

local function expect(actual: any)
	return {
		to = {
			equal = function(expected: any)
				if actual ~= expected then
					fail(("expected %s, got %s"):format(tostring(expected), tostring(actual)))
				end
			end,
			be_near = function(expectedValue: number, tolerance: number)
				if math.abs(actual - expectedValue) > tolerance then
					fail(("%f not within %f of %f"):format(actual :: number, tolerance, expectedValue))
				end
			end,
		},
	}
end

-- ------------------------------------------------------------- execute

for _, entry in fs.readDir("tests") do
	if entry:match("%.spec%.luau$") then
		print("-- spec: " .. entry)
		local spec = loadChunk(fs.readFile("tests/" .. entry), entry)
		spec(describe, it, expect, req)
	end
end

print(("\nResults: %d passed, %d failed"):format(passed, failed))
if failed > 0 then
	for _, failure in failures do
		print("FAILURE:\n" .. failure)
	end
	process.exit(1)
end
