--!strict
-- Параметры экосистемы участка.

local Types = require("../Types")
local deepFreeze = require("../Util/deepFreeze")

-- Значения пустого участка до установки объектов
local BASE: Types.EcosystemParams = {
	Water = 0,
	Greenery = 0,
	Shelter = 0,
	Sunlight = 8,
	Flowers = 0,
	Pollution = 0,
}

-- Привлекательность = сумма этих параметров минус загрязнение с множителем.
-- Sunlight не входит: это ось «свет — тень», а не «лучше — хуже».
local ATTRACTIVE_PARAMS: { Types.Param } = { "Water", "Greenery", "Shelter", "Flowers" }

local STARTER_OBJECTS: { Types.StarterObject } = {
	{ type = "Tree", x = -72, z = 36, rot = 0 },
	{ type = "Tree", x = -58, z = 38, rot = 0 },
	{ type = "Rock", x = -70, z = 26, rot = 0 },
	{ type = "Flower", x = -58, z = 28, rot = 0 },
}

return deepFreeze({
	-- Границы значения любого параметра
	PARAM_MIN = 0,
	PARAM_MAX = 20,

	BASE = BASE,

	-- Прирост вклада объекта за каждый уровень выше первого
	LEVEL_EFFECT_STEP = 0.1,

	ATTRACTIVE_PARAMS = ATTRACTIVE_PARAMS,
	-- Множитель загрязнения в формуле привлекательности
	POLLUTION_PENALTY = 2,

	-- Объекты, стоящие на участке нового игрока: тип, угол области в studs и поворот.
	-- Стоят в середине зоны Forest, рядом с точкой появления игрока.
	STARTER_OBJECTS = STARTER_OBJECTS,
})
