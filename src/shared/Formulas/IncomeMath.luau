--!strict
-- Доход существ и цены. Чистые функции без обращений к движку.

local Types = require("../Types")
local Creatures = require("../Configs/Creatures")
local Objects = require("../Configs/Objects")
local Economy = require("../Configs/Economy")

local IncomeMath = {}

-- Доход существа в Coins в секунду. Для неизвестного вида — 0.
-- Редкость отдельным множителем не учитывается: она уже заложена в baseIncome.
function IncomeMath.creatureIncome(creatureId: string, level: number, rebirths: number): number
	local config = Creatures[creatureId]
	if not config then
		return 0
	end
	local levelFactor = 1 + Economy.CREATURE_LEVEL_INCOME_STEP * (level - 1)
	local rebirthFactor = 1 + Economy.REBIRTH_INCOME_STEP * rebirths
	return config.baseIncome * levelFactor * rebirthFactor
end

-- Сколько дубликатов нужно, чтобы поднять существо с уровня level на следующий.
-- nil — уровень максимальный.
function IncomeMath.duplicatesForNextLevel(level: number): number?
	if level >= Economy.CREATURE_MAX_LEVEL then
		return nil
	end
	return level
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
-- nil — объект неизвестен или не продаётся.
function IncomeMath.objectCost(objectId: string, ownedCount: number): Types.ResourceMap?
	local config = Objects[objectId]
	if not config or not config.purchasable then
		return nil
	end
	local growth = Economy.OBJECT_COST_GROWTH ^ math.max(ownedCount, 0)
	local cost: Types.ResourceMap = {}
	for resource, amount in config.cost do
		cost[resource] = math.ceil(amount * growth)
	end
	return cost
end

return IncomeMath
