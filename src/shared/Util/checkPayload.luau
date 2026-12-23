--!strict
-- Проверка payload сетевого запроса по описанию полей из Network.
-- Чистая функция: проверяет только типы, диапазоны и длину строк.

local Types = require("../Types")

local function isValidString(value: any, field: Types.PayloadField): boolean
	if type(value) ~= "string" then
		return false
	end
	return #value >= 1 and #value <= (field.maxLength or 0)
end

local function isValidInteger(value: any, field: Types.PayloadField): boolean
	if type(value) ~= "number" then
		return false
	end
	-- NaN не равен себе; бесконечность отсекается сравнением с границами
	if value ~= value or math.floor(value) ~= value then
		return false
	end
	return value >= (field.min or 0) and value <= (field.max or 0)
end

local function isValidValue(value: any, field: Types.PayloadField): boolean
	if field.kind == "string" then
		return isValidString(value, field)
	elseif field.kind == "integer" then
		return isValidInteger(value, field)
	end
	return type(value) == "boolean"
end

-- true, если payload — таблица ровно с теми полями, что описаны в fields,
-- и каждое значение проходит проверку своего поля. Лишние ключи — отказ.
local function checkPayload(fields: Types.PayloadFields, payload: any): boolean
	if type(payload) ~= "table" then
		return false
	end

	for key in payload do
		if type(key) ~= "string" or fields[key] == nil then
			return false
		end
	end

	for name, field in fields do
		if not isValidValue(payload[name], field) then
			return false
		end
	end
	return true
end

return checkPayload
