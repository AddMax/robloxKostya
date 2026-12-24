--!strict
-- Копирует таблицу вместе со всеми вложенными таблицами. Копия не заморожена.

local function copyValue(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = copyValue(child)
	end
	return copy
end

local function deepCopy<T>(value: T): T
	return copyValue(value)
end

return deepCopy
