--!strict
-- Биомы участка. Открываются строго по порядку order за Coins.
-- Цены подобраны симулятором баланса, см. docs/BALANCE.md.

local Types = require("../Types")
local deepFreeze = require("../Util/deepFreeze")

local Biomes: { [Types.BiomeId]: Types.BiomeConfig } = {
	Forest = { order = 1, price = 0 },
	Pond = { order = 2, price = 16000 },
	Meadow = { order = 3, price = 55000 },
	Cave = { order = 4, price = 170000 },
	Beach = { order = 5, price = 280000 },
	NightForest = { order = 6, price = 550000 },
}

return deepFreeze(Biomes)
