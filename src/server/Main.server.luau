--!strict
-- Точка входа сервера: запускает сервисы и проводит игроков через вход и выход.

local Players = game:GetService("Players")

local KickMessage = require(script.Parent.Lib.KickMessage)
local ActionService = require(script.Parent.Services.ActionService)
local DataService = require(script.Parent.Services.DataService)
local EconomyService = require(script.Parent.Services.EconomyService)
local PlotService = require(script.Parent.Services.PlotService)
local SettingsService = require(script.Parent.Services.SettingsService)
local StateService = require(script.Parent.Services.StateService)

type Service = {
	Init: () -> (),
	Start: () -> (),
	-- Вход игрока. false — игрок отключён, дальше его не обрабатывать.
	PlayerAdded: ((player: Player) -> boolean)?,
	-- Выход игрока. Обязан молча пропускать игрока, для которого вход не дошёл до сервиса.
	PlayerRemoving: ((player: Player) -> ())?,
}

-- Порядок списка — порядок запуска и порядок входа игрока; выход идёт в обратном порядке.
-- Зависимый сервис стоит после тех, от кого зависит.
local SERVICES: { Service } = {
	{
		Init = DataService.Init,
		Start = DataService.Start,
		PlayerAdded = DataService.PlayerAdded,
		PlayerRemoving = DataService.PlayerRemoving,
	},
	{
		Init = StateService.Init,
		Start = StateService.Start,
		PlayerRemoving = StateService.PlayerRemoving,
	},
	{
		Init = ActionService.Init,
		Start = ActionService.Start,
		PlayerRemoving = ActionService.PlayerRemoving,
	},
	{
		Init = PlotService.Init,
		Start = PlotService.Start,
		PlayerAdded = PlotService.PlayerAdded,
		PlayerRemoving = PlotService.PlayerRemoving,
	},
	{ Init = EconomyService.Init, Start = EconomyService.Start },
	{ Init = SettingsService.Init, Start = SettingsService.Start },
}

-- Вызывает обработчик сервиса; ошибка не прерывает работу остальных сервисов.
local function callHook(hook: (player: Player) -> any, player: Player): (boolean, any)
	return xpcall(hook, debug.traceback, player)
end

local function removePlayer(player: Player)
	for index = #SERVICES, 1, -1 do
		local onRemoving = SERVICES[index].PlayerRemoving
		if onRemoving then
			local ok, message = callHook(onRemoving, player)
			if not ok then
				warn("[Main] PlayerRemoving failed:", player.UserId, message)
			end
		end
	end
end

-- Проводит игрока через сервисы по порядку. false — вход прерван.
local function tryAddToServices(player: Player): boolean
	for _, service in SERVICES do
		local onAdded = service.PlayerAdded
		if onAdded then
			local ok, result = callHook(onAdded, player)
			if not ok then
				warn("[Main] PlayerAdded failed:", player.UserId, result)
				player:Kick(KickMessage.Internal)
				return false
			end
			if result ~= true then
				return false
			end
		end
	end
	return StateService.sendSnapshot(player)
end

local function addPlayer(player: Player)
	local isAdded = tryAddToServices(player)
	-- Вход прерван на середине, либо игрок вышел, пока грузился профиль (тогда его
	-- PlayerRemoving отработал раньше, чем сервисы что-то для него создали): убираем созданное.
	if not isAdded or not player:IsDescendantOf(Players) then
		removePlayer(player)
	end
end

for _, service in SERVICES do
	service.Init()
end
for _, service in SERVICES do
	service.Start()
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(removePlayer)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end
