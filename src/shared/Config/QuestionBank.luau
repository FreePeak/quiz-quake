--!strict
-- Inline question bank. Craft laws applied: distractors are plausible
-- and same-scale as the answer (years vs years, animals vs animals), no
-- "all of the above" crutches, difficulty curves easy -> hard within a
-- round. Correct answers NEVER cross the wire marked — clients receive
-- option texts only.

export type Question = {
	id: string,
	category: string,
	difficulty: number, -- 1 easy .. 3 hard
	text: string,
	options: { string }, -- 4 options, [1] is ALWAYS correct in source;
	correctIndex: number, -- server shuffles per question at runtime
}

local bank = {
	questions = {},
	byId = {},
}

local function add(q)
	table.insert(bank.questions, q)
	bank.byId[q.id] = q
end

-- Easy openers ---------------------------------------------------------

add({
	id = "q_planet",
	category = "Space",
	difficulty = 1,
	text = "Which planet is known as the Red Planet?",
	options = { "Mars", "Venus", "Jupiter", "Mercury" },
	correctIndex = 1,
})

add({
	id = "q_spider",
	category = "Animals",
	difficulty = 1,
	text = "How many legs does a spider have?",
	options = { "8", "6", "10", "12" },
	correctIndex = 1,
})

add({
	id = "q_ocean",
	category = "Geography",
	difficulty = 1,
	text = "Which is the largest ocean on Earth?",
	options = { "Pacific", "Atlantic", "Indian", "Arctic" },
	correctIndex = 1,
})

add({
	id = "q_rainbow",
	category = "Science",
	difficulty = 1,
	text = "How many colors are in a rainbow?",
	options = { "7", "5", "9", "6" },
	correctIndex = 1,
})

add({
	id = "q_bee",
	category = "Animals",
	difficulty = 1,
	text = "What do bees collect from flowers?",
	options = { "Nectar", "Sap", "Pollen dust only", "Dew" },
	correctIndex = 1,
})

add({
	id = "q_clock",
	category = "General",
	difficulty = 1,
	text = "How many minutes are in a quarter hour?",
	options = { "15", "20", "25", "30" },
	correctIndex = 1,
})

add({
	id = "q_penguin",
	category = "Animals",
	difficulty = 1,
	text = "Penguins live mostly on which continent?",
	options = { "Antarctica", "Africa", "Australia", "Europe" },
	correctIndex = 1,
})

-- Medium middle --------------------------------------------------------

add({
	id = "q_speedlight",
	category = "Science",
	difficulty = 2,
	text = "Approximately how fast does light travel?",
	options = { "300,000 km/s", "150,000 km/s", "30,000 km/s", "3,000 km/s" },
	correctIndex = 1,
})

add({
	id = "q_mona",
	category = "Art",
	difficulty = 2,
	text = "Who painted the Mona Lisa?",
	options = { "Leonardo da Vinci", "Michelangelo", "Raphael", "Donatello" },
	correctIndex = 1,
})

add({
	id = "q_desert",
	category = "Geography",
	difficulty = 2,
	text = "Which is the largest desert on Earth?",
	options = { "Antarctic Desert", "Sahara", "Gobi", "Arabian" },
	correctIndex = 1,
})

add({
	id = "q_element",
	category = "Science",
	difficulty = 2,
	text = "What is the chemical symbol for gold?",
	options = { "Au", "Ag", "Go", "Gd" },
	correctIndex = 1,
})

add({
	id = "q_wall",
	category = "History",
	difficulty = 2,
	text = "In which year did the Berlin Wall fall?",
	options = { "1989", "1979", "1991", "1985" },
	correctIndex = 1,
})

add({
	id = "q_octopus",
	category = "Animals",
	difficulty = 2,
	text = "How many hearts does an octopus have?",
	options = { "3", "1", "2", "8" },
	correctIndex = 1,
})

add({
	id = "q_volcano",
	category = "Science",
	difficulty = 2,
	text = "What is molten rock underground called?",
	options = { "Magma", "Lava", "Obsidian", "Basalt" },
	correctIndex = 1,
})

add({
	id = "q_amazon",
	category = "Geography",
	difficulty = 2,
	text = "The Amazon rainforest is mostly in which country?",
	options = { "Brazil", "Peru", "Colombia", "Venezuela" },
	correctIndex = 1,
})

-- Hard closers -----------------------------------------------------------

add({
	id = "q_titanic",
	category = "History",
	difficulty = 3,
	text = "In which year did the Titanic sink?",
	options = { "1912", "1905", "1918", "1920" },
	correctIndex = 1,
})

add({
	id = "q_bones",
	category = "Biology",
	difficulty = 3,
	text = "How many bones are in the adult human body?",
	options = { "206", "180", "230", "256" },
	correctIndex = 1,
})

add({
	id = "q_marie",
	category = "Science",
	difficulty = 3,
	text = "Who discovered radium?",
	options = { "Marie Curie", "Isaac Newton", "Charles Darwin", "Nikola Tesla" },
	correctIndex = 1,
})

add({
	id = "q_eiffel",
	category = "Landmarks",
	difficulty = 3,
	text = "How tall is the Eiffel Tower (including antennas)?",
	options = { "330 m", "250 m", "410 m", "180 m" },
	correctIndex = 1,
})

add({
	id = "q_honey",
	category = "Food",
	difficulty = 3,
	text = "What is honey primarily made of?",
	options = { "Fructose and glucose", "Sucrose only", "Maltose", "Lactose" },
	correctIndex = 1,
})

return bank
