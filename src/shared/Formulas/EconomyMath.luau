--!strict
-- Проверки сумм валют и ресурсов. Чистые функции: сервер по ним списывает,
-- клиент — показывает, хватает ли на покупку.

local Types = require("../Types")
local Economy = require("../Configs/Economy")

local EconomyMath = {}

-- true, если amount годится как сумма начисления или списания:
-- целое конечное неотрицательное число.
function EconomyMath.isValidAmount(amount: any): boolean
	if type(amount) ~= "number" then
		return false
	end
	-- NaN не равен себе
	if amount ~= amount or amount == math.huge then
		return false
	end
	return amount >= 0 and math.floor(amount) == amount
end

-- true, если resource — известный ресурс.
function EconomyMath.isResource(resource: any): boolean
	return type(resource) == "string" and (Economy.START_RESOURCES :: any)[resource] ~= nil
end

-- true, если цена состоит из известных ресурсов и допустимых сумм.
function EconomyMath.isValidCost(cost: Types.ResourceMap): boolean
	for resource, amount in cost do
		if not EconomyMath.isResource(resource) or not EconomyMath.isValidAmount(amount) then
			return false
		end
	end
	return true
end

-- true, если запаса resources хватает на цену cost. Недопустимая цена — false.
function EconomyMath.canAfford(resources: Types.ResourceMap, cost: Types.ResourceMap): boolean
	if not EconomyMath.isValidCost(cost) then
		return false
	end
	for resource, amount in cost do
		local owned = resources[resource]
		-- Сравнение с NaN ложно, поэтому условие записано через «не хватает ли»
		if type(owned) ~= "number" or not (owned >= amount) then
			return false
		end
	end
	return true
end

return EconomyMath
