--!strict
-- Общие типы данных. Используются сервером, клиентом и симулятором баланса.

export type Param = "Water" | "Greenery" | "Shelter" | "Sunlight" | "Flowers" | "Pollution"
export type Resource = "Seeds" | "Stones" | "Droplets"
export type Rarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"
export type BiomeId = "Forest" | "Pond" | "Meadow" | "Cave" | "Beach" | "NightForest"

-- Граница требования: значение параметра должно быть не меньше min и не больше max
export type Bound = { min: number?, max: number? }
export type Requirements = { [Param]: Bound }

export type EcosystemParams = { [Param]: number }

export type ResourceMap = { [Resource]: number }

export type CreatureConfig = {
	name: string,
	biomes: { BiomeId },
	rarity: Rarity,
	requirements: Requirements,
	baseIncome: number,
}

-- Размер объекта на сетке участка, в клетках
export type GridSize = { x: number, z: number }

-- Прямоугольник на участке в studs относительно его начала.
-- Нижние границы включены, верхние — нет.
export type Bounds = { minX: number, maxX: number, minZ: number, maxZ: number }

export type ObjectConfig = {
	cost: ResourceMap,
	effect: { [Param]: number },
	maxLevel: number,
	size: GridSize,
	-- Биом, который должен быть открыт, чтобы объект можно было поставить
	biome: BiomeId,
	-- false — объект появляется только игровыми событиями (мусор)
	purchasable: boolean,
}

export type BiomeConfig = {
	order: number,
	price: number,
	bounds: Bounds,
}

-- Объект на участке в том объёме, который нужен формулам
export type PlacedObject = {
	type: string,
	level: number,
}

export type OpenBiomes = { [BiomeId]: boolean }

-- Объект в профиле игрока. x и z — угол занимаемой области с наименьшими координатами,
-- в studs относительно начала участка и кратно шагу сетки.
-- rot — число четвертей оборота от 0 до 3. Высота в профиле не хранится.
export type SavedObject = {
	uid: string,
	type: string,
	x: number,
	z: number,
	rot: number,
	level: number,
}

-- Объект, который стоит на участке нового игрока. Поля — как у SavedObject.
export type StarterObject = {
	type: string,
	x: number,
	z: number,
	rot: number,
}

-- Прирученное существо в профиле игрока. Редкость и доход берутся из конфига по type.
export type OwnedCreature = {
	uid: string,
	type: string,
	level: number,
	equipped: boolean,
}

-- Дикое существо на участке. В профиль не попадает.
-- expiresAt — серверное время, после которого существо уходит.
export type WildCreature = {
	uid: string,
	type: string,
	x: number,
	z: number,
	expiresAt: number,
}

export type DailyState = {
	lastClaimDay: number,
	streak: number,
}

export type QuestState = {
	progress: number,
	isClaimed: boolean,
}

export type SettingKey = "sound" | "music" | "advisor"
export type Settings = { [SettingKey]: boolean }

export type PlayerStats = {
	playTime: number,
}

-- Профиль игрока в том виде, в каком он сохраняется. Только сериализуемые значения.
export type PlayerData = {
	Version: number,
	Coins: number,
	Gems: number,
	Resources: ResourceMap,
	Objects: { SavedObject },
	Creatures: { OwnedCreature },
	Biomes: { BiomeId },
	Rebirths: number,
	Daily: DailyState,
	Quests: { [string]: QuestState },
	Settings: Settings,
	-- Последние идентификаторы покупок за Robux, чтобы товар не выдался дважды
	PurchaseIds: { string },
	Stats: PlayerStats,
}

-- Сведения об участке, которые видят все игроки сервера
export type PlotPublicState = {
	ownerUserId: number,
}

-- Состояние, которое сервер отправляет клиенту: часть профиля и общие сведения сервера.
-- Ключи Plots — номера участков строкой.
export type ClientState = {
	Coins: number,
	Gems: number,
	Resources: ResourceMap,
	Objects: { SavedObject },
	Creatures: { OwnedCreature },
	Biomes: { BiomeId },
	Rebirths: number,
	Daily: DailyState,
	Quests: { [string]: QuestState },
	Settings: Settings,
	Plots: { [string]: PlotPublicState },
}

-- Действия, которые клиент может запросить через канал Action
export type ActionName =
	"PlaceObject"
	| "UpgradeObject"
	| "RemoveObject"
	| "CollectResource"
	| "TameCreature"
	| "EquipCreature"
	| "UnequipCreature"
	| "MergeCreatures"
	| "SellCreature"
	| "OpenBiome"
	| "Rebirth"
	| "ClaimDaily"
	| "ClaimQuest"
	| "SetSetting"
	| "RequestAdvice"

-- Описание одного поля payload. min и max — для integer, maxLength — для string.
export type PayloadField = {
	kind: "string" | "integer" | "boolean",
	min: number?,
	max: number?,
	maxLength: number?,
}
export type PayloadFields = { [string]: PayloadField }

-- Лимит частоты: не больше count запросов за perSeconds секунд
export type RateLimit = {
	count: number,
	perSeconds: number,
}

export type ActionSpec = {
	fields: PayloadFields,
	rate: RateLimit,
}

return {}
