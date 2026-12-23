--!strict
-- Приход диких существ: вероятность за тик и выбор вида.
-- Чистые функции: случайные числа передаются аргументами.

local Types = require("../Types")
local Creatures = require("../Configs/Creatures")
local SpawnConfig = require("../Configs/Spawn")
local EcosystemMath = require("./EcosystemMath")
local safeClamp = require("../Util/safeClamp")

export type EligibleByRarity = { [Types.Rarity]: { string } }

local SpawnMath = {}

-- Идентификаторы видов в постоянном порядке, чтобы выбор не зависел от порядка обхода таблицы
local sortedCreatureIds: { string } = {}
for id in Creatures do
	table.insert(sortedCreatureIds, id)
end
table.sort(sortedCreatureIds)

-- Вероятность прихода существа за один тик.
function SpawnMath.spawnChance(attractiveness: number): number
	local chance = SpawnConfig.SPAWN_CHANCE_BASE
		+ SpawnConfig.SPAWN_CHANCE_PER_ATTRACTIVENESS * attractiveness
	return safeClamp(chance, 0, SpawnConfig.SPAWN_CHANCE_MAX)
end

-- true, если вид может прийти: открыт хотя бы один его биом и выполнены требования.
function SpawnMath.isEligible(
	creatureId: string,
	params: Types.EcosystemParams,
	openBiomes: Types.OpenBiomes
): boolean
	local config = Creatures[creatureId]
	if not config then
		return false
	end

	local hasOpenBiome = false
	for _, biome in config.biomes do
		if openBiomes[biome] then
			hasOpenBiome = true
			break
		end
	end
	return hasOpenBiome and EcosystemMath.meets(config.requirements, params)
end

-- Подходящие виды, сгруппированные по редкости.
function SpawnMath.eligibleByRarity(
	params: Types.EcosystemParams,
	openBiomes: Types.OpenBiomes
): EligibleByRarity
	local result: EligibleByRarity = {}
	for _, id in sortedCreatureIds do
		if SpawnMath.isEligible(id, params, openBiomes) then
			local rarity = Creatures[id].rarity
			local list = result[rarity]
			if not list then
				list = {}
				result[rarity] = list
			end
			table.insert(list, id)
		end
	end
	return result
end

-- Вес редкости с учётом защиты от невезения.
-- commonStreak — сколько существ Common пришло подряд.
function SpawnMath.rarityWeight(rarity: Types.Rarity, commonStreak: number): number
	local weight = SpawnConfig.RARITY_WEIGHT[rarity]
	if rarity == "Common" then
		return weight
	end
	local pity = 1 + SpawnConfig.PITY_STEP * safeClamp(commonStreak, 0, math.huge)
	return weight * math.min(pity, SpawnConfig.PITY_MAX)
end

-- Выбирает вид существа. rollRarity и rollCreature — случайные числа из [0, 1).
-- Возвращает nil, если подходящих видов нет.
function SpawnMath.pick(
	eligible: EligibleByRarity,
	commonStreak: number,
	rollRarity: number,
	rollCreature: number
): string?
	local totalWeight = 0
	for _, rarity in SpawnConfig.RARITY_ORDER do
		if eligible[rarity] then
			totalWeight += SpawnMath.rarityWeight(rarity, commonStreak)
		end
	end
	if totalWeight <= 0 then
		return nil
	end

	local threshold = rollRarity * totalWeight
	local chosen: { string } = {}
	for _, rarity in SpawnConfig.RARITY_ORDER do
		local list = eligible[rarity]
		if list then
			chosen = list
			threshold -= SpawnMath.rarityWeight(rarity, commonStreak)
			if threshold < 0 then
				break
			end
		end
	end
	if #chosen == 0 then
		return nil
	end

	local index = math.clamp(math.floor(rollCreature * #chosen) + 1, 1, #chosen)
	return chosen[index]
end

return SpawnMath
