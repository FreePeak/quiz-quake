--!strict
-- HUD: question card with four A-D answer buttons, timer bar, streak
-- badge, live scoreboard. Clients receive option TEXTS unmarked — the
-- correct index only arrives at reveal.

local Players = game:GetService("Players")

local UI = {}

local player = Players.LocalPlayer
local refs: { [string]: any } = {}
local network: any

local OPTION_COLORS = {
	Color3.fromRGB(230, 70, 70),
	Color3.fromRGB(60, 150, 230),
	Color3.fromRGB(240, 170, 50),
	Color3.fromRGB(90, 190, 100),
}

local function make(className: string, props, parent: Instance?): Instance
	local inst = Instance.new(className)
	for key, value in props do
		(inst :: any)[key] = value
	end
	inst.Parent = parent
	return inst
end

function UI.refreshBoard(board: { any })
	if not refs.boardList then
		return
	end
	refs.boardList:ClearAllChildren()
	for index, entry in board or {} do
		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = index == 1 and Color3.fromRGB(255, 230, 120) or Color3.fromRGB(220, 220, 230),
			TextScaled = true,
			Font = index == 1 and Enum.Font.GothamBlack or Enum.Font.Gotham,
			Text = ("#%d %s — %d"):format(index, entry.name, entry.total or 0),
		}, refs.boardList)
	end
end

function UI.refreshState(state)
	if not state or not refs.gui then
		return
	end

	UI.refreshBoard(state.board)

	if state.phase == "question" then
		refs.phase.Text = ("QUESTION %d — %ds"):format(state.questionNumber or 0, state.secondsLeft or 0)
	elseif state.phase == "reveal" then
		refs.phase.Text = "REVEAL"
	else
		refs.phase.Text = ("NEXT QUESTION IN %ds"):format(state.secondsLeft or 0)
	end
end

--- Show a question. Options arrive UNMARKED.
function UI.showQuestion(category: string, text: string, options: { string })
	refs.category.Text = ("[%s]"):format(category or "?")
	refs.question.Text = tostring(text)

	for index = 1, 4 do
		local button = refs.optionButtons[index]
		local label = options and options[index]
		button.Visible = label ~= nil
		button.Text = label and ("%s) %s"):format(("ABCD"):sub(index, index), label) or ""
		button.BackgroundColor3 = OPTION_COLORS[index]
	end

	refs.timerFill.Size = UDim2.fromScale(1, 1)
end

--- Reveal highlights the correct option.
function UI.reveal(correctIndex: number)
	for index = 1, 4 do
		local button = refs.optionButtons[index]
		if button.Visible then
			if index == correctIndex then
				button.BackgroundColor3 = Color3.fromRGB(80, 240, 120)
			else
				button.BackgroundColor3 = button.BackgroundColor3:Lerp(Color3.new(0.2, 0.2, 0.2), 0.6)
			end
		end
	end
end

function UI.Init(net)
	network = net
	local gui = make("ScreenGui", { Name = "QuizQuakeUI", ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))

	refs.phase = make("TextLabel", {
		Size = UDim2.fromOffset(420, 28),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(255, 230, 120),
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		Text = "",
	}, gui)

	refs.category = make("TextLabel", {
		Size = UDim2.fromOffset(300, 24),
		Position = UDim2.new(0.5, -210, 0.5, -180),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(140, 200, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true,
		Font = Enum.Font.GothamBold,
		Text = "",
	}, gui)

	refs.question = make("TextLabel", {
		Size = UDim2.fromOffset(420, 60),
		Position = UDim2.new(0.5, -210, 0.5, -152),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(245, 245, 252),
		TextScaled = true,
		TextWrapped = true,
		Font = Enum.Font.GothamBold,
		Text = "Get ready...",
	}, gui)

	-- Timer bar under the question text.
	refs.timerBack = make("Frame", {
		Size = UDim2.fromOffset(420, 10),
		Position = UDim2.new(0.5, -210, 0.5, -84),
		BackgroundColor3 = Color3.fromRGB(40, 40, 48),
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, refs.timerBack)
	refs.timerFill = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(255, 200, 70),
		BorderSizePixel = 0,
	}, refs.timerBack)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, refs.timerFill)

	-- Four answer buttons in a 2x2 grid.
	refs.optionButtons = {}
	for index = 1, 4 do
		local column = (index - 1) % 2
		local row = math.floor((index - 1) / 2)
		local button = make("TextButton", {
			Size = UDim2.fromOffset(205, 62),
			Position = UDim2.new(0.5, -210 + column * 215, 0.5, -60 + row * 72),
			BackgroundColor3 = OPTION_COLORS[index],
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			TextWrapped = true,
			Font = Enum.Font.GothamBold,
			Text = "",
			Visible = false,
		}, gui)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
		button.MouseButton1Click:Connect(function()
			if button.Visible then
				task.spawn(function()
					network.SubmitAnswer(index)
				end)
			end
		end)
		table.insert(refs.optionButtons, button)
	end

	refs.streak = make("TextLabel", {
		Size = UDim2.fromOffset(200, 30),
		Position = UDim2.new(0, 12, 1, -42),
		BackgroundTransparency = 1,
		TextColor3 = Color3.fromRGB(255, 160, 90),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		Text = "",
	}, gui)

	-- Scoreboard panel.
	local boardFrame = make("Frame", {
		Size = UDim2.fromOffset(210, 250),
		Position = UDim2.new(1, -224, 0, 96),
		BackgroundColor3 = Color3.fromRGB(26, 24, 34),
		BackgroundTransparency = 0.25,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, boardFrame)
	refs.boardList = make("Frame", {
		Size = UDim2.new(1, -16, 1, -30),
		Position = UDim2.fromOffset(8, 26),
		BackgroundTransparency = 1,
	}, boardFrame)
	make("UIListLayout", { Padding = UDim.new(0, 4) }, refs.boardList)

	refs.gui = gui

	-- Timer bar animation between server round-state syncs.
	task.spawn(function()
		while true do
			task.wait(0.1)
			if refs.question.Text ~= "Get ready..." and refs.timerFill.Size.X.Scale > 0 then
				refs.timerFill.Size = UDim2.fromScale(math.max(0, refs.timerFill.Size.X.Scale - 0.01), 1)
			end
		end
	end)

	network.RoundStateChanged:Connect(UI.refreshState)
	network.QuestionShown:Connect(function(category, text, options)
		UI.showQuestion(category, text, options)
	end)
	network.QuestionReveal:Connect(function(correctIndex)
		UI.reveal(correctIndex)
	end)
	network.AnswerResult:Connect(function(wasCorrect, points, bonus, streakLevel)
		if wasCorrect then
			refs.phase.Text = ("+%d (+%d streak)!"):format(points or 0, bonus or 0)
			refs.streak.Text = streakLevel >= 2 and ("STREAK x%d!"):format(streakLevel) or ""
		else
			refs.streak.Text = ""
		end
	end)
	network.Notified:Connect(function(message)
		refs.phase.Text = tostring(message)
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			local state = network.GetRoundState()
			if state then
				UI.refreshState(state)
			end
		end
	end)
end

return UI
