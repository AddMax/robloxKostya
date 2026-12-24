--!strict
-- Геометрия участка. Границы биомов на участке — в Configs/Biomes.

local deepFreeze = require("../Util/deepFreeze")

return deepFreeze({
	-- Шаг сетки строительства, studs. Координаты и размеры объектов кратны ему.
	GRID_SIZE = 2,

	-- Число участков на сервере; совпадает с максимумом игроков в настройках игры
	PLOT_COUNT = 6,

	-- Имена экземпляров карты. Участок — Workspace/<PLOTS_FOLDER_NAME>/<номер>.
	PLOTS_FOLDER_NAME = "Plots",
	-- Часть-якорь: её положение и поворот задают начало координат и оси участка,
	-- её высота — уровень земли
	ORIGIN_NAME = "RI_Origin",
	-- Точка появления владельца участка
	SPAWN_NAME = "RI_Spawn",
	-- Папки участка для построек и существ
	OBJECTS_FOLDER_NAME = "Objects",
	CREATURES_FOLDER_NAME = "Creatures",
	-- Барьер закрытого биома: префикс и идентификатор биома
	BARRIER_NAME_PREFIX = "RI_Barrier_",
})
