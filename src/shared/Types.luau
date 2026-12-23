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

export type ObjectConfig = {
	cost: ResourceMap,
	effect: { [Param]: number },
	maxLevel: number,
	-- Биом, который должен быть открыт, чтобы объект можно было поставить
	biome: BiomeId,
	-- false — объект появляется только игровыми событиями (мусор)
	purchasable: boolean,
}

export type BiomeConfig = {
	order: number,
	price: number,
}

-- Объект на участке в том объёме, который нужен формулам
export type PlacedObject = {
	type: string,
	level: number,
}

export type OpenBiomes = { [BiomeId]: boolean }

return {}
