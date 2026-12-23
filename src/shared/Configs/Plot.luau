--!strict
-- Геометрия участка. Границы биомов на участке — в Configs/Biomes.

local deepFreeze = require("../Util/deepFreeze")

return deepFreeze({
	-- Шаг сетки строительства, studs. Координаты и размеры объектов кратны ему.
	GRID_SIZE = 2,
})
