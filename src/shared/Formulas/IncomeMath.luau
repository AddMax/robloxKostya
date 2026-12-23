--!strict
-- Доход существ и цены. Чистые функции без обращений к движку.

local Types = require("../Types")
local Creatures = require("../Configs/Creatures")
local Objects = require("../Configs/Objects")
local Economy = require("../Configs/Economy")
local safeClamp = require("../Util/safeClamp")

local IncomeMath = {}

-- Доход существа в Coins в секунду. Для неизвестного вида — 0.
-- Редкость отдельным множителем не учитывается: она уже заложена в baseIncome.
-- Уровень ограничивается диапазоном от 1 до максимального, перерождения — снизу нулём.
function IncomeMath.creatureIncome(creatureId: string, level: number, rebirths: number): number
	local config = Creatures[creatureId]
	if not config then
		return 0
	end
	local safeLevel = safeClamp(level, 1, Economy.CREATURE_MAX_LEVEL)
	local safeRebirths = safeClamp(rebirths, 0, math.huge)
	local levelFactor = 1 + Economy.CREATURE_LEVEL_INCOME_STEP * (safeLevel - 1)
	local rebirthFactor = 1 + Economy.REBIRTH_INCOME_STEP * safeRebirths
	return config.baseIncome * levelFactor * rebirthFactor
end

-- Сколько дубликатов нужно, чтобы поднять существо с уровня level на следующий.
-- nil — уровень максимальный. Уровень ниже первого считается первым.
function IncomeMath.duplicatesForNextLevel(level: number): number?
	local safeLevel = safeClamp(level, 1, Economy.CREATURE_MAX_LEVEL)
	if safeLevel >= Economy.CREATURE_MAX_LEVEL then
		return nil
	end
	return safeLevel
end

-- Сколько Coins даёт продажа лишнего дубликата.
function IncomeMath.duplicateSellPrice(creatureId: string): number
	local config = Creatures[creatureId]
	if not config then
		return 0
	end
	return config.baseIncome * Economy.DUPLICATE_SELL_SECONDS
end

-- Цена установки объекта, если на участке уже стоит ownedCount объектов этого типа.
-- nil — объект неизвестен или не продаётся. ownedCount ограничивается диапазоном
-- от 0 до лимита объектов, чтобы цена всегда была конечным числом.
function IncomeMath.objectCost(objectId: string, ownedCount: number): Types.ResourceMap?
	local config = Objects[objectId]
	if not config or not config.purchasable then
		return nil
	end
	local growth = Economy.OBJECT_COST_GROWTH ^ safeClamp(ownedCount, 0, Economy.MAX_OBJECTS)
	local cost: Types.ResourceMap = {}
	for resource, amount in config.cost do
		cost[resource] = math.ceil(amount * growth)
	end
	return cost
end

-- Цена улучшения объекта с уровня level на следующий, в Coins.
-- nil — объект неизвестен или уровень уже максимальный. Уровень ниже первого считается первым.
function IncomeMath.objectUpgradeCost(objectId: string, level: number): number?
	local config = Objects[objectId]
	if not config then
		return nil
	end
	local safeLevel = safeClamp(level, 1, config.maxLevel)
	if safeLevel >= config.maxLevel then
		return nil
	end

	local resourceTotal = 0
	for _, amount in config.cost do
		resourceTotal += amount
	end
	local growth = Economy.OBJECT_UPGRADE_COST_GROWTH ^ (safeLevel - 1)
	return math.ceil(resourceTotal * Economy.OBJECT_UPGRADE_COINS_PER_RESOURCE * growth)
end

return IncomeMath
