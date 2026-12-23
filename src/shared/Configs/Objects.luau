--!strict
-- Объекты, которые ставятся на участок. Ключ — идентификатор и имя ассета модели.
-- effect — вклад в параметры экосистемы на первом уровне.
-- size — занимаемая область в клетках сетки до поворота.

local Types = require("../Types")
local deepFreeze = require("../Util/deepFreeze")

local Objects: { [string]: Types.ObjectConfig } = {
	Tree = {
		cost = { Seeds = 10 },
		effect = { Greenery = 2, Shelter = 1, Sunlight = -1 },
		maxLevel = 5,
		size = { x = 2, z = 2 },
		biome = "Forest",
		purchasable = true,
	},
	Bush = {
		cost = { Seeds = 5 },
		effect = { Greenery = 1 },
		maxLevel = 5,
		size = { x = 1, z = 1 },
		biome = "Forest",
		purchasable = true,
	},
	Rock = {
		cost = { Stones = 8 },
		effect = { Shelter = 2 },
		maxLevel = 5,
		size = { x = 1, z = 1 },
		biome = "Forest",
		purchasable = true,
	},
	Flower = {
		cost = { Seeds = 5 },
		effect = { Flowers = 2 },
		maxLevel = 5,
		size = { x = 1, z = 1 },
		biome = "Forest",
		purchasable = true,
	},
	Campfire = {
		cost = { Stones = 10 },
		effect = { Pollution = 1, Sunlight = 1 },
		maxLevel = 1,
		size = { x = 1, z = 1 },
		biome = "Forest",
		purchasable = true,
	},
	Pond = {
		cost = { Stones = 15, Droplets = 10 },
		effect = { Water = 3, Greenery = 1 },
		maxLevel = 5,
		size = { x = 3, z = 3 },
		biome = "Pond",
		purchasable = true,
	},
	Beehive = {
		cost = { Seeds = 20, Droplets = 10 },
		effect = { Flowers = 1, Greenery = 1 },
		maxLevel = 3,
		size = { x = 1, z = 1 },
		biome = "Meadow",
		purchasable = true,
	},
	OpenField = {
		cost = { Seeds = 10 },
		effect = { Sunlight = 2 },
		maxLevel = 3,
		size = { x = 3, z = 3 },
		biome = "Meadow",
		purchasable = true,
	},
	Cave = {
		cost = { Stones = 50 },
		effect = { Shelter = 5, Sunlight = -2 },
		maxLevel = 3,
		size = { x = 3, z = 3 },
		biome = "Cave",
		purchasable = true,
	},
	Trash = {
		cost = {},
		effect = { Pollution = 3 },
		maxLevel = 1,
		size = { x = 1, z = 1 },
		biome = "Forest",
		purchasable = false,
	},
}

return deepFreeze(Objects)
