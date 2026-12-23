--!strict
-- Валюты, ресурсы, лимиты и правила прогрессии существ.

local deepFreeze = require("../Util/deepFreeze")

return deepFreeze({
	START_COINS = 0,
	START_GEMS = 0,
	START_RESOURCES = { Seeds = 50, Stones = 20, Droplets = 10 },

	MAX_COINS = 1e12,
	MAX_GEMS = 1e9,
	MAX_RESOURCE = 1e6,

	-- Сбор ресурса с узла на участке
	GATHER_YIELD = 1,
	GATHER_COOLDOWN = 4,

	-- Каждый следующий объект того же типа дороже предыдущего в OBJECT_COST_GROWTH раз
	OBJECT_COST_GROWTH = 1.3,
	MAX_OBJECTS = 200,

	-- Улучшение объекта за Coins. Цена перехода с уровня N на N+1:
	-- сумма ресурсов базовой цены объекта × OBJECT_UPGRADE_COINS_PER_RESOURCE
	-- × OBJECT_UPGRADE_COST_GROWTH ^ (N − 1).
	-- Числа предварительные: симулятор улучшения не моделирует, см. docs/BALANCE.md.
	OBJECT_UPGRADE_COINS_PER_RESOURCE = 20,
	OBJECT_UPGRADE_COST_GROWTH = 2.5,

	-- Существа
	EQUIP_SLOTS = 3,
	INVENTORY_CAP = 100,
	CREATURE_MAX_LEVEL = 5,
	-- Прирост дохода за каждый уровень выше первого
	CREATURE_LEVEL_INCOME_STEP = 0.25,
	-- Дубликат вида сливается в уровень: для перехода с уровня N на N+1 нужно N дубликатов.
	-- Дубликат существа максимального уровня продаётся за baseIncome * DUPLICATE_SELL_SECONDS.
	DUPLICATE_SELL_SECONDS = 60,

	-- Прирост дохода за каждое перерождение
	REBIRTH_INCOME_STEP = 0.5,
})
