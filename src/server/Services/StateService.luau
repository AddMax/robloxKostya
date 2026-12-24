--!strict
-- Отправка состояния клиентам: полный снимок при входе и изменения по путям.
-- Состояние клиента — часть его профиля плюс общие сведения сервера (кто владеет каким участком).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Shared.Network)
local Types = require(ReplicatedStorage.Shared.Types)
local StatePath = require(ReplicatedStorage.Shared.Util.StatePath)
local Remotes = require(script.Parent.Parent.Lib.Remotes)
local DataService = require(script.Parent.DataService)

-- Поля профиля, которые видит клиент. PurchaseIds и Stats ему не нужны.
local PROFILE_FIELDS = {
	"Coins",
	"Gems",
	"Resources",
	"Objects",
	"Creatures",
	"Biomes",
	"Rebirths",
	"Daily",
	"Quests",
	"Settings",
}

local stateEvent: RemoteEvent? = nil
-- Общие сведения сервера, одинаковые для всех клиентов
local publicState: { [string]: any } = {}
-- Игроки, получившие снимок. Остальным изменения не шлются: они придут в снимке.
local readyPlayers: { [Player]: boolean } = {}

local StateService = {}

local function isProfilePath(path: string): boolean
	local root = StatePath.split(path)[1]
	return table.find(PROFILE_FIELDS, root) ~= nil
end

function StateService.Init() end

function StateService.Start()
	stateEvent = Remotes.get().State
end

-- Отправляет игроку полный снимок состояния. false — профиль не загружен.
-- Вызывается в конце входа, когда все сервисы подготовили данные игрока.
function StateService.sendSnapshot(player: Player): boolean
	local data = DataService.getData(player)
	local event = stateEvent
	if not data or not event then
		return false
	end

	local snapshot: { [string]: any } = table.clone(publicState)
	for _, field in PROFILE_FIELDS do
		snapshot[field] = (data :: any)[field]
	end

	readyPlayers[player] = true
	event:FireClient(player, Network.StateMessage.Snapshot, snapshot :: Types.ClientState)
	return true
end

-- Сообщает игроку новое значение части его профиля. Сервис, изменивший профиль,
-- вызывает это сразу после изменения. Массивы передаются целиком.
function StateService.patch(player: Player, path: string, value: any)
	if not isProfilePath(path) then
		error(`[StateService] patch: путь не относится к профилю: {path}`)
	end
	local event = stateEvent
	if event and readyPlayers[player] then
		event:FireClient(player, Network.StateMessage.Patch, path, value)
	end
end

-- Меняет общие сведения сервера и рассылает изменение всем игрокам, получившим снимок.
-- value = nil удаляет значение.
function StateService.setPublic(path: string, value: any)
	if isProfilePath(path) or not StatePath.set(publicState, path, value) then
		error(`[StateService] setPublic: недопустимый путь: {path}`)
	end
	local event = stateEvent
	if not event then
		return
	end
	for player in readyPlayers do
		event:FireClient(player, Network.StateMessage.Patch, path, value)
	end
end

function StateService.PlayerRemoving(player: Player)
	readyPlayers[player] = nil
end

return StateService
