--!strict
-- Описание сети: каналы, действия клиента с формой payload и лимитами частоты, коды ответов.
-- Только данные. Сами RemoteFunction и RemoteEvent создаёт сервер, обработчики живут в сервисах.

local Types = require("./Types")
local deepFreeze = require("./Util/deepFreeze")

-- Технические границы входных данных. Это защита от мусора в запросе,
-- а не игровые правила: границы участка и биомов проверяет BuildService.
local MAX_ID_LENGTH = 40
local MAX_COORDINATE = 512
local MAX_ROTATION = 3

local ID_FIELD: Types.PayloadField = { kind = "string", maxLength = MAX_ID_LENGTH }
local COORDINATE_FIELD: Types.PayloadField =
	{ kind = "integer", min = -MAX_COORDINATE, max = MAX_COORDINATE }

local ACTIONS: { [Types.ActionName]: Types.ActionSpec } = {
	PlaceObject = {
		fields = {
			type = ID_FIELD,
			x = COORDINATE_FIELD,
			z = COORDINATE_FIELD,
			rot = { kind = "integer", min = 0, max = MAX_ROTATION },
		},
		rate = { count = 5, perSeconds = 1 },
	},
	UpgradeObject = {
		fields = { uid = ID_FIELD },
		rate = { count = 5, perSeconds = 1 },
	},
	RemoveObject = {
		fields = { uid = ID_FIELD },
		rate = { count = 5, perSeconds = 1 },
	},
	CollectResource = {
		fields = { nodeId = ID_FIELD },
		rate = { count = 10, perSeconds = 1 },
	},
	TameCreature = {
		fields = { uid = ID_FIELD },
		rate = { count = 5, perSeconds = 1 },
	},
	EquipCreature = {
		fields = { uid = ID_FIELD },
		rate = { count = 5, perSeconds = 1 },
	},
	UnequipCreature = {
		fields = { uid = ID_FIELD },
		rate = { count = 5, perSeconds = 1 },
	},
	-- uid — существо, чей уровень повышается; дубликаты для слияния выбирает сервер
	MergeCreatures = {
		fields = { uid = ID_FIELD },
		rate = { count = 5, perSeconds = 1 },
	},
	SellCreature = {
		fields = { uid = ID_FIELD },
		rate = { count = 5, perSeconds = 1 },
	},
	OpenBiome = {
		fields = { biome = ID_FIELD },
		rate = { count = 2, perSeconds = 1 },
	},
	Rebirth = {
		fields = {},
		rate = { count = 1, perSeconds = 5 },
	},
	ClaimDaily = {
		fields = {},
		rate = { count = 1, perSeconds = 2 },
	},
	ClaimQuest = {
		fields = { questId = ID_FIELD },
		rate = { count = 2, perSeconds = 1 },
	},
	SetSetting = {
		fields = { key = ID_FIELD, value = { kind = "boolean" } },
		rate = { count = 5, perSeconds = 1 },
	},
	RequestAdvice = {
		fields = {},
		rate = { count = 1, perSeconds = 3 },
	},
}

return deepFreeze({
	-- Папка в ReplicatedStorage, в которую сервер кладёт каналы
	REMOTES_FOLDER_NAME = "Remotes",

	-- Имена каналов: Action — RemoteFunction, State и Notify — RemoteEvent
	Channel = {
		Action = "Action",
		State = "State",
		Notify = "Notify",
	},

	-- Первый аргумент сообщения канала State
	StateMessage = {
		Snapshot = "snapshot",
		Patch = "patch",
	},

	Actions = ACTIONS,

	-- Коды отказа в ответе на действие. Текст для игрока по коду собирает клиент.
	ErrorCode = {
		-- Общие, из порядка обработки запроса
		UnknownAction = "UnknownAction",
		RateLimited = "RateLimited",
		InvalidPayload = "InvalidPayload",
		NotLoaded = "NotLoaded",
		Internal = "Internal",

		-- Проверки обработчиков
		UnknownId = "UnknownId",
		NotFound = "NotFound",
		NotOwner = "NotOwner",
		TooFar = "TooFar",

		-- Экономика
		NotEnoughResources = "NotEnoughResources",
		NotEnoughCoins = "NotEnoughCoins",

		-- Строительство
		InvalidPosition = "InvalidPosition",
		PositionOccupied = "PositionOccupied",
		BiomeLocked = "BiomeLocked",
		NotPurchasable = "NotPurchasable",
		ObjectLimit = "ObjectLimit",
		MaxLevel = "MaxLevel",
		NodeOnCooldown = "NodeOnCooldown",

		-- Существа
		InventoryFull = "InventoryFull",
		NoFreeSlot = "NoFreeSlot",
		AlreadyEquipped = "AlreadyEquipped",
		NotEquipped = "NotEquipped",
		NotEnoughDuplicates = "NotEnoughDuplicates",

		-- Биомы и прогрессия
		BiomeAlreadyOpen = "BiomeAlreadyOpen",
		BiomeOutOfOrder = "BiomeOutOfOrder",
		AlreadyClaimed = "AlreadyClaimed",
		NotCompleted = "NotCompleted",
		NotAvailable = "NotAvailable",
	},

	-- Коды уведомлений канала Notify
	NotifyCode = {
		CreatureArrived = "CreatureArrived",
		CreatureLeft = "CreatureLeft",
		TrashArrived = "TrashArrived",
		Advice = "Advice",
	},
})
