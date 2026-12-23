--!strict
-- Виды существ. Ключ таблицы — идентификатор вида и имя ассета модели.
-- Существо может прийти, если открыт хотя бы один из его биомов
-- и выполнены все требования к параметрам экосистемы.

local Types = require("../Types")
local deepFreeze = require("../Util/deepFreeze")

local Creatures: { [string]: Types.CreatureConfig } = {
	-- Forest
	rabbit = {
		name = "Rabbit",
		biomes = { "Forest", "Meadow" },
		rarity = "Common",
		requirements = { Greenery = { min = 2 }, Flowers = { min = 1 } },
		baseIncome = 2,
	},
	squirrel = {
		name = "Squirrel",
		biomes = { "Forest" },
		rarity = "Common",
		requirements = { Greenery = { min = 3 }, Shelter = { min = 1 } },
		baseIncome = 3,
	},
	fox = {
		name = "Fox",
		biomes = { "Forest" },
		rarity = "Rare",
		requirements = { Greenery = { min = 4 }, Shelter = { min = 2 } },
		baseIncome = 5,
	},
	owl = {
		name = "Owl",
		biomes = { "Forest", "Cave", "NightForest" },
		rarity = "Rare",
		requirements = { Shelter = { min = 4 }, Sunlight = { max = 2 } },
		baseIncome = 6,
	},
	deer = {
		name = "Deer",
		biomes = { "Forest" },
		rarity = "Epic",
		requirements = { Greenery = { min = 6 }, Water = { min = 3 } },
		baseIncome = 15,
	},
	spirit = {
		name = "Spirit",
		biomes = { "Forest", "NightForest" },
		rarity = "Secret",
		requirements = {
			Water = { min = 10 },
			Greenery = { min = 10 },
			Shelter = { min = 10 },
			Sunlight = { min = 10 },
			Flowers = { min = 10 },
			Pollution = { max = 2 },
		},
		baseIncome = 300,
	},

	-- Pond
	frog = {
		name = "Frog",
		biomes = { "Pond" },
		rarity = "Common",
		requirements = { Water = { min = 2 }, Greenery = { min = 1 } },
		baseIncome = 1,
	},
	duck = {
		name = "Duck",
		biomes = { "Pond" },
		rarity = "Common",
		requirements = { Water = { min = 3 }, Greenery = { min = 2 } },
		baseIncome = 2,
	},
	fish = {
		name = "Fish",
		biomes = { "Pond" },
		rarity = "Common",
		requirements = { Water = { min = 4 } },
		baseIncome = 2,
	},
	koi = {
		name = "Koi",
		biomes = { "Pond" },
		rarity = "Rare",
		requirements = { Water = { min = 6 }, Flowers = { min = 2 } },
		baseIncome = 8,
	},
	turtle = {
		name = "Turtle",
		biomes = { "Pond", "Beach" },
		rarity = "Epic",
		requirements = { Water = { min = 5 }, Shelter = { min = 2 } },
		baseIncome = 18,
	},
	lotus = {
		name = "Lotus",
		biomes = { "Pond" },
		rarity = "Legendary",
		requirements = { Water = { min = 8 }, Flowers = { min = 4 } },
		baseIncome = 45,
	},

	-- Meadow
	bee = {
		name = "Bee",
		biomes = { "Meadow" },
		rarity = "Common",
		requirements = { Flowers = { min = 2 }, Greenery = { min = 1 } },
		baseIncome = 2,
	},
	butterfly = {
		name = "Butterfly",
		biomes = { "Meadow" },
		rarity = "Common",
		requirements = { Flowers = { min = 3 } },
		baseIncome = 2,
	},
	hedgehog = {
		name = "Hedgehog",
		biomes = { "Meadow" },
		rarity = "Rare",
		requirements = { Greenery = { min = 3 }, Shelter = { min = 2 } },
		baseIncome = 7,
	},
	ladybug = {
		name = "Ladybug",
		biomes = { "Meadow" },
		rarity = "Rare",
		requirements = { Flowers = { min = 4 }, Sunlight = { min = 3 } },
		baseIncome = 8,
	},
	unicorn = {
		name = "Unicorn",
		biomes = { "Meadow" },
		rarity = "Mythic",
		requirements = { Flowers = { min = 8 }, Greenery = { min = 6 } },
		baseIncome = 150,
	},

	-- Cave
	bat = {
		name = "Bat",
		biomes = { "Cave" },
		rarity = "Common",
		requirements = { Shelter = { min = 3 }, Sunlight = { max = 4 } },
		baseIncome = 3,
	},
	spider = {
		name = "Spider",
		biomes = { "Cave" },
		rarity = "Common",
		requirements = { Shelter = { min = 4 } },
		baseIncome = 3,
	},
	crystal = {
		name = "Crystal",
		biomes = { "Cave" },
		rarity = "Epic",
		requirements = { Shelter = { min = 6 }, Sunlight = { max = 3 } },
		baseIncome = 20,
	},
	golem = {
		name = "Golem",
		biomes = { "Cave" },
		rarity = "Legendary",
		requirements = { Shelter = { min = 8 }, Sunlight = { max = 2 } },
		baseIncome = 50,
	},
	phoenix = {
		name = "Phoenix",
		biomes = { "Cave" },
		rarity = "Mythic",
		requirements = { Shelter = { min = 8 }, Sunlight = { max = 1 } },
		baseIncome = 120,
	},

	-- Beach
	crab = {
		name = "Crab",
		biomes = { "Beach" },
		rarity = "Common",
		requirements = { Water = { min = 3 }, Shelter = { min = 1 } },
		baseIncome = 2,
	},
	seagull = {
		name = "Seagull",
		biomes = { "Beach" },
		rarity = "Common",
		requirements = { Water = { min = 2 }, Sunlight = { min = 4 } },
		baseIncome = 2,
	},
	starfish = {
		name = "Starfish",
		biomes = { "Beach" },
		rarity = "Rare",
		requirements = { Water = { min = 4 }, Sunlight = { min = 3 } },
		baseIncome = 7,
	},
	dolphin = {
		name = "Dolphin",
		biomes = { "Beach" },
		rarity = "Epic",
		requirements = { Water = { min = 7 }, Sunlight = { min = 4 } },
		baseIncome = 25,
	},
	pearl = {
		name = "Pearl",
		biomes = { "Beach" },
		rarity = "Legendary",
		requirements = { Water = { min = 9 }, Sunlight = { min = 5 } },
		baseIncome = 60,
	},

	-- NightForest
	moth = {
		name = "Moth",
		biomes = { "NightForest" },
		rarity = "Common",
		requirements = { Sunlight = { max = 3 }, Flowers = { min = 1 } },
		baseIncome = 2,
	},
	wolf = {
		name = "Wolf",
		biomes = { "NightForest" },
		rarity = "Epic",
		requirements = { Greenery = { min = 5 }, Shelter = { min = 3 } },
		baseIncome = 22,
	},
	firefly = {
		name = "Firefly",
		biomes = { "NightForest" },
		rarity = "Legendary",
		requirements = { Flowers = { min = 5 }, Sunlight = { max = 3 } },
		baseIncome = 40,
	},
	ghost = {
		name = "Ghost",
		biomes = { "NightForest" },
		rarity = "Mythic",
		requirements = { Sunlight = { max = 1 }, Pollution = { max = 2 } },
		baseIncome = 130,
	},
}

return deepFreeze(Creatures)
