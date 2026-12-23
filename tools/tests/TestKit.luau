-- Минимальный набор для тестов под Lune: группы, тесты и проверки.
-- Спецификации вызывают TestKit.group и TestKit.test при подключении, итог печатает run.luau.

local TestKit = {}

-- Допуск сравнения дробных чисел
local EPSILON = 1e-9

local passedCount = 0
local failures: { string } = {}
local currentGroup = ""

local function describe(value: any): string
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in value do
		table.insert(keys, tostring(key))
	end
	table.sort(keys)
	local parts = {}
	for _, key in keys do
		local child = value[key]
		if child == nil then
			child = value[tonumber(key) :: any]
		end
		table.insert(parts, key .. " = " .. describe(child))
	end
	return "{ " .. table.concat(parts, ", ") .. " }"
end

local function isDeepEqual(left: any, right: any): boolean
	if type(left) ~= "table" or type(right) ~= "table" then
		return left == right
	end
	for key, value in left do
		if not isDeepEqual(value, right[key]) then
			return false
		end
	end
	for key in right do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function fail(label: string?, details: string)
	error((label and (label .. ": ") or "") .. details, 0)
end

-- Объединяет тесты под общим заголовком.
function TestKit.group(name: string, body: () -> ())
	local previous = currentGroup
	currentGroup = name
	body()
	currentGroup = previous
end

-- Запускает один тест; первая несработавшая проверка завершает его.
function TestKit.test(name: string, body: () -> ())
	local ok, message = pcall(body)
	if ok then
		passedCount += 1
	else
		table.insert(failures, `{currentGroup} / {name}\n    {message}`)
	end
end

function TestKit.equal(actual: any, expected: any, label: string?)
	if actual ~= expected then
		fail(label, `ожидалось {describe(expected)}, получено {describe(actual)}`)
	end
end

-- Сравнение дробных чисел с допуском.
function TestKit.near(actual: number, expected: number, label: string?)
	if actual ~= actual or math.abs(actual - expected) > EPSILON then
		fail(label, `ожидалось {expected}, получено {actual}`)
	end
end

-- Сравнение таблиц по содержимому.
function TestKit.same(actual: any, expected: any, label: string?)
	if not isDeepEqual(actual, expected) then
		fail(label, `ожидалось {describe(expected)}, получено {describe(actual)}`)
	end
end

function TestKit.isTrue(value: any, label: string?)
	if value ~= true then
		fail(label, `ожидалось true, получено {describe(value)}`)
	end
end

function TestKit.isFalse(value: any, label: string?)
	if value ~= false then
		fail(label, `ожидалось false, получено {describe(value)}`)
	end
end

-- Проверяет, что число конечно: не NaN и не бесконечность.
function TestKit.isFinite(value: number, label: string?)
	if value ~= value or value == math.huge or value == -math.huge then
		fail(label, `ожидалось конечное число, получено {value}`)
	end
end

-- Печатает итог и возвращает число упавших тестов.
function TestKit.report(): number
	for _, failure in failures do
		print("ПРОВАЛ  " .. failure)
	end
	print(`Тестов пройдено: {passedCount}, провалено: {#failures}`)
	return #failures
end

return TestKit
