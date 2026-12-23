--!strict
-- Биомы участка. Открываются строго по порядку order за Coins.
-- Цены подобраны симулятором баланса, см. docs/BALANCE.md.

local Types = require("../Types")
local deepFreeze = require("../Util/deepFreeze")

-- Участок — прямоугольник 144 × 96 studs с началом координат в центре, шесть зон 48 × 48.
-- Зоны идут змейкой, чтобы каждый следующий биом граничил с предыдущим:
--
--   z от 0 до 48:    Forest       Pond    Meadow
--   z от −48 до 0:   NightForest  Beach   Cave
--   x:               −72…−24      −24…24  24…72
local Biomes: { [Types.BiomeId]: Types.BiomeConfig } = {
	Forest = {
		order = 1,
		price = 0,
		bounds = { minX = -72, maxX = -24, minZ = 0, maxZ = 48 },
	},
	Pond = {
		order = 2,
		price = 16000,
		bounds = { minX = -24, maxX = 24, minZ = 0, maxZ = 48 },
	},
	Meadow = {
		order = 3,
		price = 55000,
		bounds = { minX = 24, maxX = 72, minZ = 0, maxZ = 48 },
	},
	Cave = {
		order = 4,
		price = 170000,
		bounds = { minX = 24, maxX = 72, minZ = -48, maxZ = 0 },
	},
	Beach = {
		order = 5,
		price = 280000,
		bounds = { minX = -24, maxX = 24, minZ = -48, maxZ = 0 },
	},
	NightForest = {
		order = 6,
		price = 550000,
		bounds = { minX = -72, maxX = -24, minZ = -48, maxZ = 0 },
	},
}

return deepFreeze(Biomes)
