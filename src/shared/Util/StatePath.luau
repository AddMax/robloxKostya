--!strict
-- Пути в состоянии игрока: строки вида "Resources.Seeds". Пустая строка — всё состояние.
-- Сегмент пути — всегда строковый ключ словаря. Массивы (Objects, Creatures, Biomes)
-- по элементам не адресуются и заменяются целиком.

local SEPARATOR = "."

local StatePath = {}

-- Разбивает путь на сегменты. Пустой путь — пустой список.
function StatePath.split(path: string): { string }
	if path == "" then
		return {}
	end
	return string.split(path, SEPARATOR)
end

-- Значение по пути. nil — пути нет или на пути встретилось не-таблица.
function StatePath.get(root: any, path: string): any
	local current = root
	for _, segment in StatePath.split(path) do
		if type(current) ~= "table" then
			return nil
		end
		current = current[segment]
	end
	return current
end

-- Записывает значение по пути, создавая недостающие промежуточные таблицы; nil удаляет ключ.
-- false — путь пустой, содержит пустой сегмент или проходит через значение, которое не таблица.
function StatePath.set(root: { [string]: any }, path: string, value: any): boolean
	local segments = StatePath.split(path)
	if #segments == 0 or table.find(segments, "") then
		return false
	end

	-- Сначала проверка всего пути, чтобы при отказе не оставить созданных таблиц
	local probe: any = root
	for index = 1, #segments - 1 do
		probe = probe[segments[index]]
		if probe == nil then
			break
		end
		if type(probe) ~= "table" then
			return false
		end
	end

	local current = root
	for index = 1, #segments - 1 do
		local segment = segments[index]
		if current[segment] == nil then
			current[segment] = {}
		end
		current = current[segment]
	end
	current[segments[#segments]] = value
	return true
end

-- true, если изменение по пути changed затрагивает значение по пути observed:
-- пути совпадают либо один из них лежит внутри другого.
function StatePath.isRelated(changed: string, observed: string): boolean
	local changedSegments = StatePath.split(changed)
	local observedSegments = StatePath.split(observed)
	for index = 1, math.min(#changedSegments, #observedSegments) do
		if changedSegments[index] ~= observedSegments[index] then
			return false
		end
	end
	return true
end

return StatePath
