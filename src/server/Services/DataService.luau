--!strict
-- Профили игроков: загрузка с блокировкой сессии, миграция и проверка данных, сохранение при выходе.
-- Остальные сервисы получают данные игрока только отсюда.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileSchema = require(ReplicatedStorage.Shared.ProfileSchema)
local Types = require(ReplicatedStorage.Shared.Types)
local ProfileStore = require(ServerScriptService.Vendor.ProfileStore)
local KickMessage = require(script.Parent.Parent.Lib.KickMessage)

type Profile = ProfileStore.Profile<Types.PlayerData>

-- Имя хранилища и префикс ключа. Менять нельзя: это адрес сохранений игроков.
local STORE_NAME = "PlayerData"
local KEY_PREFIX = "Player_"

local playerStore: ProfileStore.ProfileStore<Types.PlayerData>? = nil
-- В Studio профили живут только в памяти: настоящее хранилище не читается и не пишется
local isMockStore = false

local profiles: { [Player]: Profile } = {}
local sessionStartedAt: { [Player]: number } = {}

local DataService = {}

local function reject(player: Player, message: string, reason: string)
	warn("[DataService] profile rejected:", player.UserId, reason)
	player:Kick(message)
end

-- Запрашивает сессию профиля. nil — загрузка не удалась или игрок вышел, не дождавшись.
local function startSession(player: Player): Profile?
	local store = playerStore
	if not store then
		return nil
	end
	local source = if isMockStore then store.Mock else store
	-- В описании типов ProfileStore у параметров нет поля Cancel, хотя модуль его поддерживает
	local params: any = {
		Cancel = function(): boolean
			return not player:IsDescendantOf(Players)
		end,
	}

	local ok, result = pcall(function(): Profile?
		return source:StartSessionAsync(KEY_PREFIX .. player.UserId, params)
	end)
	if not ok then
		warn("[DataService] StartSessionAsync failed:", player.UserId, result)
		return nil
	end
	return result
end

-- Доводит данные до текущей схемы и проверяет их. false — данными пользоваться нельзя.
-- При отказе данные остаются такими, какими загрузились (не считая недостающих полей по умолчанию).
local function tryPrepareData(profile: Profile): boolean
	local data: any = profile.Data
	local migrated = ProfileSchema.migrate(data)
	if not migrated then
		return false
	end
	if migrated.Version ~= data.Version then
		table.clear(data)
		for key, value in migrated :: any do
			data[key] = value
		end
	end
	profile:Reconcile()
	return ProfileSchema.isValid(data)
end

function DataService.Init()
	-- Тип шаблона в ProfileStore описан пересечением, под которое запись профиля не подходит
	local template: any = ProfileSchema.createDefault()
	playerStore = ProfileStore.New(STORE_NAME, template)
	isMockStore = RunService:IsStudio()
end

function DataService.Start() end

-- Загружает профиль игрока. false — профиль не загружен, игрок отключён (или уже вышел);
-- новые данные при сбое не создаются и ничего не записывается поверх старых.
function DataService.PlayerAdded(player: Player): boolean
	local profile = startSession(player)
	if not profile then
		reject(player, KickMessage.LoadFailed, "session not started")
		return false
	end

	profile:AddUserId(player.UserId)
	if not tryPrepareData(profile) then
		profile:EndSession()
		reject(player, KickMessage.DataInvalid, "invalid data or unknown version")
		return false
	end

	-- Сессию может забрать другой сервер: тогда игрок здесь больше не играет
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		sessionStartedAt[player] = nil
		player:Kick(KickMessage.SessionEnded)
	end)

	-- Игрок мог выйти, пока профиль загружался: PlayerRemoving для него уже отработал
	if not player:IsDescendantOf(Players) then
		profile:EndSession()
		return false
	end

	profiles[player] = profile
	sessionStartedAt[player] = os.clock()
	return true
end

-- Сохраняет и отпускает профиль. Для игрока без профиля ничего не делает.
function DataService.PlayerRemoving(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end

	local startedAt = sessionStartedAt[player]
	if startedAt then
		local data: Types.PlayerData = profile.Data
		data.Stats.playTime += math.max(os.clock() - startedAt, 0)
	end

	profiles[player] = nil
	sessionStartedAt[player] = nil
	profile:EndSession()
end

-- Данные игрока для чтения и изменения сервисами. nil — профиль не загружен или уже отпущен.
function DataService.getData(player: Player): Types.PlayerData?
	local profile = profiles[player]
	if not profile then
		return nil
	end
	return profile.Data
end

-- true, если профиль игрока загружен и с ним можно работать.
function DataService.isLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

return DataService
