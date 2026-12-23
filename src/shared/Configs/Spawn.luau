--!strict
-- Приход диких существ. Числа подобраны симулятором баланса, см. docs/BALANCE.md.

local Types = require("../Types")
local deepFreeze = require("../Util/deepFreeze")

-- Сначала выбирается редкость среди тех, для которых есть подходящие виды,
-- затем равновероятно вид внутри редкости.
local RARITY_ORDER: { Types.Rarity } = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
local RARITY_WEIGHT: { [Types.Rarity]: number } = {
	Common = 100,
	Rare = 1.5,
	Epic = 1.5,
	Legendary = 0.25,
	Mythic = 0.2,
	Secret = 0.05,
}

return deepFreeze({
	-- Период проверки участка, секунды
	TICK_SECONDS = 10,
	-- Сколько дикое существо ждёт приручения
	WILD_LIFETIME_SECONDS = 60,
	MAX_WILD_PER_PLOT = 5,

	-- Вероятность прихода за тик: BASE + PER_ATTRACTIVENESS * привлекательность, не выше MAX
	SPAWN_CHANCE_BASE = 0.08,
	SPAWN_CHANCE_PER_ATTRACTIVENESS = 0.004,
	SPAWN_CHANCE_MAX = 0.40,

	RARITY_ORDER = RARITY_ORDER,
	RARITY_WEIGHT = RARITY_WEIGHT,

	-- Защита от невезения: каждый приход Common подряд увеличивает вес остальных
	-- редкостей на PITY_STEP (доля от исходного веса), но не более чем в PITY_MAX раз.
	PITY_STEP = 0.4,
	PITY_MAX = 10,
})
