--!strict
-- Расчёт параметров экосистемы участка. Чистые функции без обращений к движку.

local Types = require("../Types")
local EcosystemConfig = require("../Configs/Ecosystem")
local Objects = require("../Configs/Objects")
local safeClamp = require("../Util/safeClamp")

local EcosystemMath = {}

-- Параметры участка по списку стоящих на нём объектов.
-- Объекты неизвестного типа пропускаются; уровень ограничивается диапазоном от 1 до maxLevel.
function EcosystemMath.compute(objects: { Types.PlacedObject }): Types.EcosystemParams
	local params: Types.EcosystemParams = table.clone(EcosystemConfig.BASE)

	for _, object in objects do
		local config = Objects[object.type]
		if config then
			local level = safeClamp(object.level, 1, config.maxLevel)
			local levelFactor = 1 + EcosystemConfig.LEVEL_EFFECT_STEP * (level - 1)
			for param, amount in config.effect do
				params[param] += amount * levelFactor
			end
		end
	end

	for param, value in params do
		params[param] = safeClamp(value, EcosystemConfig.PARAM_MIN, EcosystemConfig.PARAM_MAX)
	end
	return params
end

-- Общая привлекательность участка; не бывает отрицательной.
function EcosystemMath.attractiveness(params: Types.EcosystemParams): number
	local total = 0
	for _, param in EcosystemConfig.ATTRACTIVE_PARAMS do
		total += params[param]
	end
	total -= params.Pollution * EcosystemConfig.POLLUTION_PENALTY
	return math.max(total, 0)
end

-- true, если параметры укладываются во все границы требований.
function EcosystemMath.meets(
	requirements: Types.Requirements,
	params: Types.EcosystemParams
): boolean
	for param, bound in requirements do
		local value = params[param]
		if bound.min and value < bound.min then
			return false
		end
		if bound.max and value > bound.max then
			return false
		end
	end
	return true
end

return EcosystemMath
