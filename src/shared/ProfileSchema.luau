--!strict
-- Схема профиля игрока: значения по умолчанию, миграции между версиями, проверка формы.
-- Чистые функции: загрузкой и сохранением занимается DataService на сервере.

local Types = require("./Types")
local Biomes = require("./Configs/Biomes")
local Economy = require("./Configs/Economy")
local EcosystemConfig = require("./Configs/Ecosystem")
local deepCopy = require("./Util/deepCopy")
local deepFreeze = require("./Util/deepFreeze")

local CURRENT_VERSION = 1

-- Конфиг заморожен и описан точным набором полей; здесь он нужен как словарь ресурсов
local START_RESOURCES: Types.ResourceMap = Economy.START_RESOURCES :: any

local DEFAULT_SETTINGS: Types.Settings = deepFreeze({ sound = true, music = true, advisor = true })

-- Шаги миграции: ключ — версия, с которой шаг переводит данные на следующую.
-- Шаг меняет переданную таблицу на месте. Старые поля под новый смысл не переиспользуются.
local MIGRATIONS: { [number]: (data: any) -> () } = {}

local ProfileSchema = {}

ProfileSchema.CURRENT_VERSION = CURRENT_VERSION
ProfileSchema.DEFAULT_SETTINGS = DEFAULT_SETTINGS

local function isCount(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function isInteger(value: any): boolean
	return isCount(value) and math.floor(value) == value
end

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- true, если value — массив без пропусков, каждый элемент которого проходит проверку.
local function isArrayOf(value: any, isValidItem: (item: any) -> boolean): boolean
	if type(value) ~= "table" then
		return false
	end
	local length = #value
	for key, item in value do
		local isIndex = type(key) == "number" and key >= 1 and key <= length
		if not isIndex or math.floor(key) ~= key or not isValidItem(item) then
			return false
		end
	end
	return true
end

-- true, если value — словарь со строковыми ключами, каждое значение которого проходит проверку.
local function isDictionaryOf(value: any, isValidItem: (item: any) -> boolean): boolean
	if type(value) ~= "table" then
		return false
	end
	for key, item in value do
		if type(key) ~= "string" or not isValidItem(item) then
			return false
		end
	end
	return true
end

local function isString(value: any): boolean
	return type(value) == "string"
end

local function isBoolean(value: any): boolean
	return type(value) == "boolean"
end

local function isSavedObject(value: any): boolean
	return type(value) == "table"
		and isString(value.uid)
		and isString(value.type)
		and isFiniteNumber(value.x)
		and isFiniteNumber(value.z)
		and isInteger(value.rot)
		and isInteger(value.level)
end

local function isOwnedCreature(value: any): boolean
	return type(value) == "table"
		and isString(value.uid)
		and isString(value.type)
		and isInteger(value.level)
		and isBoolean(value.equipped)
end

local function isQuestState(value: any): boolean
	return type(value) == "table" and isCount(value.progress) and isBoolean(value.isClaimed)
end

local function isResourceMap(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	for resource in START_RESOURCES do
		if not isCount(value[resource]) then
			return false
		end
	end
	return true
end

local function isDailyState(value: any): boolean
	return type(value) == "table" and isInteger(value.lastClaimDay) and isInteger(value.streak)
end

local function isStats(value: any): boolean
	return type(value) == "table" and isCount(value.playTime)
end

local function starterObjects(): { Types.SavedObject }
	local objects: { Types.SavedObject } = {}
	for index, starter in EcosystemConfig.STARTER_OBJECTS do
		table.insert(objects, {
			uid = `starter{index}`,
			type = starter.type,
			x = starter.x,
			z = starter.z,
			rot = starter.rot,
			level = 1,
		})
	end
	return objects
end

-- Биомы, открытые с самого начала: те, что ничего не стоят.
local function starterBiomes(): { Types.BiomeId }
	local biomes: { Types.BiomeId } = {}
	for id, config in Biomes do
		if config.price == 0 then
			table.insert(biomes, id)
		end
	end
	table.sort(biomes)
	return biomes
end

-- Профиль нового игрока. Каждый вызов возвращает независимую копию.
function ProfileSchema.createDefault(): Types.PlayerData
	return {
		Version = CURRENT_VERSION,
		Coins = Economy.START_COINS,
		Gems = Economy.START_GEMS,
		Resources = deepCopy(START_RESOURCES),
		Objects = starterObjects(),
		Creatures = {},
		Biomes = starterBiomes(),
		Rebirths = 0,
		Daily = { lastClaimDay = 0, streak = 0 },
		Quests = {},
		Settings = deepCopy(DEFAULT_SETTINGS),
		PurchaseIds = {},
		Stats = { playTime = 0 },
	}
end

-- Копия данных, доведённая до текущей версии схемы. Исходная таблица не меняется.
-- nil — версия не число, новее текущей или для неё нет шага миграции.
function ProfileSchema.migrate(data: any): Types.PlayerData?
	if type(data) ~= "table" or not isInteger(data.Version) then
		return nil
	end
	local version: number = data.Version
	if version < 1 or version > CURRENT_VERSION then
		return nil
	end

	local migrated = deepCopy(data)
	for fromVersion = version, CURRENT_VERSION - 1 do
		local step = MIGRATIONS[fromVersion]
		if not step then
			return nil
		end
		step(migrated)
		migrated.Version = fromVersion + 1
	end
	return migrated
end

-- true, если данные имеют форму профиля текущей версии: все поля на месте и нужных типов,
-- числа конечны и неотрицательны. Существование видов и объектов в конфигах не проверяется.
function ProfileSchema.isValid(data: any): boolean
	if type(data) ~= "table" or data.Version ~= CURRENT_VERSION then
		return false
	end
	return isCount(data.Coins)
		and isCount(data.Gems)
		and isInteger(data.Rebirths)
		and isResourceMap(data.Resources)
		and isArrayOf(data.Objects, isSavedObject)
		and isArrayOf(data.Creatures, isOwnedCreature)
		and isArrayOf(data.Biomes, isString)
		and isDailyState(data.Daily)
		and isDictionaryOf(data.Quests, isQuestState)
		and isDictionaryOf(data.Settings, isBoolean)
		and isArrayOf(data.PurchaseIds, isString)
		and isStats(data.Stats)
end

return ProfileSchema
