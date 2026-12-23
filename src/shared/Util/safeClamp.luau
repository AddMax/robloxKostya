--!strict
-- Ограничивает число диапазоном. В отличие от math.clamp не пропускает NaN:
-- сравнения с NaN всегда ложны, поэтому такое значение прошло бы любую проверку цены или лимита.

-- Возвращает minimum, если value — NaN.
local function safeClamp(value: number, minimum: number, maximum: number): number
	if value ~= value then
		return minimum
	end
	return math.clamp(value, minimum, maximum)
end

return safeClamp
