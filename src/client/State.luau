--!strict
-- Копия состояния игрока, полученная от сервера. Единственный источник данных для контроллеров:
-- они читают значения по пути и подписываются на изменения.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StatePath = require(ReplicatedStorage.Shared.Util.StatePath)

type Observer = {
	path: string,
	callback: (value: any) -> (),
}

-- nil, пока не пришёл первый снимок
local current: { [string]: any }? = nil
local observers: { Observer } = {}

local State = {}

-- Вызывает подписчиков, чьё значение могло измениться. Каждый — в своём потоке,
-- чтобы ошибка одного контроллера не остановила остальных.
local function notify(changedPath: string)
	for _, observer in table.clone(observers) do
		if StatePath.isRelated(changedPath, observer.path) then
			task.spawn(observer.callback, StatePath.get(current, observer.path))
		end
	end
end

-- true, если первый снимок состояния уже получен.
function State.isReady(): boolean
	return current ~= nil
end

-- Текущее значение по пути вида "Resources.Seeds"; пустой путь — всё состояние.
-- nil — значения нет или снимок ещё не получен. Возвращённые таблицы менять нельзя.
function State.get(path: string): any
	return StatePath.get(current, path)
end

-- Вызывает callback сразу с текущим значением и затем при каждом изменении по этому пути,
-- внутри него или выше него. Возвращает функцию отписки.
function State.observe(path: string, callback: (value: any) -> ()): () -> ()
	local observer: Observer = { path = path, callback = callback }
	table.insert(observers, observer)
	task.spawn(callback, StatePath.get(current, path))

	return function()
		local index = table.find(observers, observer)
		if index then
			table.remove(observers, index)
		end
	end
end

-- Заменяет всё состояние снимком от сервера. Вызывается только из Main.
function State.applySnapshot(snapshot: any)
	if type(snapshot) ~= "table" then
		warn("[State] snapshot is not a table")
		return
	end
	current = snapshot
	notify("")
end

-- Применяет изменение от сервера. До первого снимка изменения пропускаются:
-- снимок придёт уже с ними. Вызывается только из Main.
function State.applyPatch(path: any, value: any)
	local state = current
	if not state then
		return
	end
	if type(path) ~= "string" or not StatePath.set(state, path, value) then
		warn("[State] patch rejected:", path)
		return
	end
	notify(path)
end

return State
