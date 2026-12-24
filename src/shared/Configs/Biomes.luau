--!strict
-- Биомы участка. Открываются строго по порядку order за Coins.
-- Цены подобраны симулятором баланса, см. docs/BALANCE.md.

local Types = require("../Types")
local deepFreeze = require("../Util/deepFreeze")

-- Участок — прямоугольник 192 × 128 studs с началом координат в центре, шесть зон 64 × 64.
-- Зоны идут змейкой, чтобы каждый следующий биом граничил с предыдущим:
--
--   z от 0 до 64:    Forest       Pond    Meadow
--   z от −64 до 0:   NightForest  Beach   Cave
--   x:               −96…−32      −32…32  32…96
local Biomes: { [Types.BiomeId]: Types.BiomeConfig } = {
	Forest = {
		order = 1,
		price = 0,
		bounds = { minX = -96, maxX = -32, minZ = 0, maxZ = 64 },
	},
	Pond = {
		order = 2,
		price = 16000,
		bounds = { minX = -32, maxX = 32, minZ = 0, maxZ = 64 },
	},
	Meadow = {
		order = 3,
		price = 55000,
		bounds = { minX = 32, maxX = 96, minZ = 0, maxZ = 64 },
	},
	Cave = {
		order = 4,
		price = 170000,
		bounds = { minX = 32, maxX = 96, minZ = -64, maxZ = 0 },
	},
	Beach = {
		order = 5,
		price = 280000,
		bounds = { minX = -32, maxX = 32, minZ = -64, maxZ = 0 },
	},
	NightForest = {
		order = 6,
		price = 550000,
		bounds = { minX = -96, maxX = -32, minZ = -64, maxZ = 0 },
	},
}

return deepFreeze(Biomes)
