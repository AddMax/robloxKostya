-- Симулятор баланса: проигрывает первую сессию «типичного» игрока посекундно
-- и сравнивает время ключевых событий с целевыми таймингами.
-- Использует те же конфиги и формулы, что и игра (src/shared).
-- Запуск: ./dev sim [прогоны] [минуты] [зерно]

local fs = require("@lune/fs")
local process = require("@lune/process")

local Biomes = require("../../src/shared/Configs/Biomes")
local Creatures = require("../../src/shared/Configs/Creatures")
local Economy = require("../../src/shared/Configs/Economy")
local EcosystemConfig = require("../../src/shared/Configs/Ecosystem")
local Objects = require("../../src/shared/Configs/Objects")
local SpawnConfig = require("../../src/shared/Configs/Spawn")
local EcosystemMath = require("../../src/shared/Formulas/EcosystemMath")
local IncomeMath = require("../../src/shared/Formulas/IncomeMath")
local SpawnMath = require("../../src/shared/Formulas/SpawnMath")

-- Допущения о поведении игрока. Это не игровые числа, а модель человека.
local PLAYER = {
	-- Доля времени, которую игрок тратит на сбор ресурсов с узлов
	GATHER_SHARE = 0.5,
	-- Вероятность, что игрок успеет приручить пришедшее существо
	TAME_CHANCE = 0.9,
	-- Как часто игрок принимает решения о покупках, секунды
	DECISION_SECONDS = 5,
	-- Насколько игрок ценит появление нового вида каждой редкости при выборе постройки
	RARITY_VALUE = { Common = 1, Rare = 3, Epic = 6, Legendary = 12, Mythic = 20, Secret = 30 },
	-- Насколько игрок ценит общую привлекательность участка
	ATTRACTIVENESS_VALUE = 0.3,
}

-- Целевые тайминги, минуты активной игры. Первые шесть — из docs/PROJECT.md,
-- биомы после Meadow — рабочие ориентиры этого симулятора.
local TARGETS = {
	{ key = "creature", label = "Первое существо", from = 0, to = 3 },
	{ key = "Rare", label = "Первое Rare", from = 10, to = 15 },
	{ key = "Pond", label = "Биом Pond", from = 20, to = 30 },
	{ key = "Epic", label = "Первое Epic", from = 30, to = 45 },
	{ key = "Meadow", label = "Биом Meadow", from = 45, to = 60 },
	{ key = "Legendary", label = "Первое Legendary", from = 60, to = 90 },
	{ key = "Mythic", label = "Первое Mythic", from = 90, to = 120 },
	{ key = "Cave", label = "Биом Cave", from = 75, to = 100 },
	{ key = "Beach", label = "Биом Beach", from = 105, to = 135 },
	{ key = "NightForest", label = "Биом NightForest", from = 140, to = 175 },
}

local CHECKPOINT_MINUTES = { 5, 10, 20, 30, 45, 60, 90, 120, 150, 180 }

local RESOURCES = { "Seeds", "Stones", "Droplets" }

local sortedObjectIds = {}
for id, config in Objects do
	if config.purchasable then
		table.insert(sortedObjectIds, id)
	end
end
table.sort(sortedObjectIds)

local sortedCreatureIds = {}
for id in Creatures do
	table.insert(sortedCreatureIds, id)
end
table.sort(sortedCreatureIds)

local biomeOrder = {}
for id in Biomes do
	table.insert(biomeOrder, id)
end
table.sort(biomeOrder, function(a, b)
	return Biomes[a].order < Biomes[b].order
end)

-- Насколько близко параметры к требованиям вида: 1 — выполнены, 0 — очень далеко.
local function satisfaction(requirements, params)
	local total, count = 0, 0
	for param, bound in requirements do
		local value = params[param]
		local part = 1
		if bound.min and value < bound.min then
			part = math.min(part, value / bound.min)
		end
		if bound.max and value > bound.max then
			part = math.min(part, math.max(0, 1 - (value - bound.max) / 4))
		end
		total += part
		count += 1
	end
	return if count > 0 then total / count else 1
end

-- Оценка участка глазами игрока: чем ближе к требованиям ценных видов, тем лучше.
local function plotScore(params, openBiomes)
	local score = PLAYER.ATTRACTIVENESS_VALUE * EcosystemMath.attractiveness(params)
	for _, id in sortedCreatureIds do
		local config = Creatures[id]
		local reachable = false
		for _, biome in config.biomes do
			if openBiomes[biome] then
				reachable = true
				break
			end
		end
		if reachable then
			score += PLAYER.RARITY_VALUE[config.rarity] * satisfaction(config.requirements, params)
		end
	end
	return score
end

local function costUnits(cost)
	local total = 0
	for _, amount in cost do
		total += amount
	end
	return total
end

local function newRun()
	local objects = {}
	local objectCounts = {}
	for _, starter in EcosystemConfig.STARTER_OBJECTS do
		local id = starter.type
		table.insert(objects, { type = id, level = 1 })
		objectCounts[id] = (objectCounts[id] or 0) + 1
	end
	return {
		coins = Economy.START_COINS,
		coinsEarned = 0,
		resources = table.clone(Economy.START_RESOURCES),
		objects = objects,
		objectCounts = objectCounts,
		openBiomes = { Forest = true },
		nextBiomeIndex = 2,
		params = EcosystemMath.compute(objects),
		inventory = {}, -- [вид] = { level, copies }
		speciesOwned = 0,
		income = 0,
		commonStreak = 0,
		eligible = nil, -- кэш подходящих видов
		buildTarget = nil, -- кэш выбранной постройки: { id, cost } или false
		firsts = {}, -- [ключ события] = минута
		checkpoints = {},
	}
end

local function invalidate(run)
	run.eligible = nil
	run.buildTarget = nil
end

-- Выбирает постройку с лучшим приростом оценки на единицу стоимости.
local function chooseBuildTarget(run)
	if #run.objects >= Economy.MAX_OBJECTS then
		return false
	end
	local baseScore = plotScore(run.params, run.openBiomes)
	local bestId, bestCost, bestRatio = nil, nil, 0

	for _, id in sortedObjectIds do
		if run.openBiomes[Objects[id].biome] then
			local cost = IncomeMath.objectCost(id, run.objectCounts[id] or 0)
			if cost then
				table.insert(run.objects, { type = id, level = 1 })
				local params = EcosystemMath.compute(run.objects)
				table.remove(run.objects)

				local gain = plotScore(params, run.openBiomes) - baseScore
				local ratio = gain / math.max(costUnits(cost), 1)
				if ratio > bestRatio + 1e-9 then
					bestId, bestCost, bestRatio = id, cost, ratio
				end
			end
		end
	end

	if bestId then
		return { id = bestId, cost = bestCost }
	end
	return false
end

local function canAfford(run, cost)
	for resource, amount in cost do
		if run.resources[resource] < amount then
			return false
		end
	end
	return true
end

local function recomputeIncome(run)
	local incomes = {}
	for id, entry in run.inventory do
		table.insert(incomes, IncomeMath.creatureIncome(id, entry.level, 0))
	end
	table.sort(incomes, function(a, b)
		return a > b
	end)
	local total = 0
	for index = 1, math.min(Economy.EQUIP_SLOTS, #incomes) do
		total += incomes[index]
	end
	run.income = total
end

local function markFirst(run, key, minute)
	if run.firsts[key] == nil then
		run.firsts[key] = minute
	end
end

local function tame(run, id, minute)
	local config = Creatures[id]
	markFirst(run, "creature", minute)
	markFirst(run, config.rarity, minute)

	local entry = run.inventory[id]
	if not entry then
		run.inventory[id] = { level = 1, copies = 0 }
		run.speciesOwned += 1
	else
		local needed = IncomeMath.duplicatesForNextLevel(entry.level)
		if needed then
			entry.copies += 1
			if entry.copies >= needed then
				entry.copies -= needed
				entry.level += 1
			end
		else
			local price = IncomeMath.duplicateSellPrice(id)
			run.coins += price
			run.coinsEarned += price
		end
	end
	recomputeIncome(run)
end

local function decide(run, minute)
	-- Биомы покупаются по порядку, как только хватает Coins
	local nextBiome = biomeOrder[run.nextBiomeIndex]
	while nextBiome and run.coins >= Biomes[nextBiome].price do
		run.coins -= Biomes[nextBiome].price
		run.openBiomes[nextBiome] = true
		run.nextBiomeIndex += 1
		markFirst(run, nextBiome, minute)
		invalidate(run)
		nextBiome = biomeOrder[run.nextBiomeIndex]
	end

	-- Постройки: игрок копит на лучшую и ставит её, когда хватает ресурсов
	for _ = 1, 5 do
		if run.buildTarget == nil then
			run.buildTarget = chooseBuildTarget(run)
		end
		local target = run.buildTarget
		if not target or not canAfford(run, target.cost) then
			break
		end
		for resource, amount in target.cost do
			run.resources[resource] -= amount
		end
		table.insert(run.objects, { type = target.id, level = 1 })
		run.objectCounts[target.id] = (run.objectCounts[target.id] or 0) + 1
		run.params = EcosystemMath.compute(run.objects)
		invalidate(run)
	end
end

local function spawnTick(run, minute)
	local attractiveness = EcosystemMath.attractiveness(run.params)
	if math.random() >= SpawnMath.spawnChance(attractiveness) then
		return
	end
	if not run.eligible then
		run.eligible = SpawnMath.eligibleByRarity(run.params, run.openBiomes)
	end
	local id = SpawnMath.pick(run.eligible, run.commonStreak, math.random(), math.random())
	if not id then
		return
	end
	if Creatures[id].rarity == "Common" then
		run.commonStreak += 1
	else
		run.commonStreak = 0
	end
	if math.random() < PLAYER.TAME_CHANCE then
		tame(run, id, minute)
	end
end

local function countEligible(run)
	local count = 0
	for _, list in SpawnMath.eligibleByRarity(run.params, run.openBiomes) do
		count += #list
	end
	return count
end

local function simulate(totalMinutes)
	local run = newRun()
	local gatherPerSecond = Economy.GATHER_YIELD / Economy.GATHER_COOLDOWN * PLAYER.GATHER_SHARE
	local checkpointIndex = 1

	for second = 1, totalMinutes * 60 do
		local minute = second / 60

		for _, resource in RESOURCES do
			run.resources[resource] =
				math.min(run.resources[resource] + gatherPerSecond, Economy.MAX_RESOURCE)
		end
		run.coins = math.min(run.coins + run.income, Economy.MAX_COINS)
		run.coinsEarned += run.income

		if second % PLAYER.DECISION_SECONDS == 0 then
			decide(run, minute)
		end
		if second % SpawnConfig.TICK_SECONDS == 0 then
			spawnTick(run, minute)
		end

		if
			CHECKPOINT_MINUTES[checkpointIndex]
			and minute >= CHECKPOINT_MINUTES[checkpointIndex]
		then
			run.checkpoints[checkpointIndex] = {
				income = run.income,
				coinsEarned = run.coinsEarned,
				objects = #run.objects,
				attractiveness = EcosystemMath.attractiveness(run.params),
				eligible = countEligible(run),
				species = run.speciesOwned,
			}
			checkpointIndex += 1
		end
	end
	return run
end

-- Статистика -----------------------------------------------------------------

local function percentile(sorted, fraction)
	if #sorted == 0 then
		return nil
	end
	local index = math.clamp(math.ceil(fraction * #sorted), 1, #sorted)
	return sorted[index]
end

local function formatNumber(value, decimals)
	if value == nil then
		return "—"
	end
	return string.format("%." .. (decimals or 1) .. "f", value)
end

local function pad(text, width)
	-- Ширина считается по символам, а не по байтам: в таблице есть кириллица
	local length = utf8.len(text) or #text
	return text .. string.rep(" ", math.max(width - length, 0))
end

local function renderTable(headers, rows)
	local widths = {}
	for column, header in headers do
		widths[column] = utf8.len(header) or #header
	end
	for _, row in rows do
		for column, cell in row do
			widths[column] = math.max(widths[column], utf8.len(cell) or #cell)
		end
	end

	local lines = {}
	local function addRow(cells)
		local parts = {}
		for column, cell in cells do
			parts[column] = pad(cell, widths[column])
		end
		table.insert(lines, "| " .. table.concat(parts, " | ") .. " |")
	end
	addRow(headers)
	local separators = {}
	for column in headers do
		separators[column] = string.rep("-", widths[column])
	end
	addRow(separators)
	for _, row in rows do
		addRow(row)
	end
	return table.concat(lines, "\n")
end

-- Запуск ---------------------------------------------------------------------

local runsCount = tonumber(process.args[1]) or 300
local totalMinutes = tonumber(process.args[2]) or 180
local seed = tonumber(process.args[3]) or 1
math.randomseed(seed)

local runs = {}
for index = 1, runsCount do
	runs[index] = simulate(totalMinutes)
end

local output = {}
local function emit(text)
	table.insert(output, text)
end

emit(
	`# Симуляция баланса: {runsCount} прогонов по {totalMinutes} минут, зерно {seed}`
)
emit("")
emit("## События и целевые тайминги (минуты)")
emit("")

local milestoneRows = {}
local hits = 0
for _, target in TARGETS do
	local times = {}
	for _, run in runs do
		local minute = run.firsts[target.key]
		if minute then
			table.insert(times, minute)
		end
	end
	table.sort(times)
	local reached = #times / runsCount
	-- Прогоны, где событие не случилось, считаются как «позже конца симуляции»
	local padded = table.clone(times)
	for _ = #times + 1, runsCount do
		table.insert(padded, math.huge)
	end
	local median = percentile(padded, 0.5)
	local p10, p90 = percentile(padded, 0.1), percentile(padded, 0.9)
	local function show(value)
		return if value == math.huge then `>{totalMinutes}` else formatNumber(value)
	end
	local inTarget = median ~= math.huge and median >= target.from and median <= target.to
	if inTarget then
		hits += 1
	end
	table.insert(milestoneRows, {
		target.label,
		`{target.from}–{target.to}`,
		show(median),
		show(p10),
		show(p90),
		formatNumber(reached * 100, 0) .. "%",
		if inTarget then "да" else "НЕТ",
	})
end
emit(renderTable({
	"Событие",
	"Цель",
	"Медиана",
	"10 %",
	"90 %",
	"Случилось",
	"В цели",
}, milestoneRows))
emit("")
emit(`Медиана в целевом диапазоне: {hits} из {#TARGETS}.`)
emit("")
emit("## Состояние по минутам (медианы)")
emit("")

local checkpointRows = {}
for index, minute in CHECKPOINT_MINUTES do
	if minute > totalMinutes then
		break
	end
	local function medianOf(field)
		local values = {}
		for _, run in runs do
			table.insert(values, run.checkpoints[index][field])
		end
		table.sort(values)
		return percentile(values, 0.5)
	end
	table.insert(checkpointRows, {
		tostring(minute),
		formatNumber(medianOf("income"), 1),
		formatNumber(medianOf("coinsEarned"), 0),
		formatNumber(medianOf("objects"), 0),
		formatNumber(medianOf("attractiveness"), 0),
		formatNumber(medianOf("eligible"), 0),
		formatNumber(medianOf("species"), 0),
	})
end
emit(renderTable({
	"Минута",
	"Доход/с",
	"Заработано",
	"Объектов",
	"Привлек.",
	"Видов доступно",
	"Видов в коллекции",
}, checkpointRows))
emit("")

local text = table.concat(output, "\n")
print(text)

local outDir = "tools/balance_sim/out"
if not fs.isDir(outDir) then
	fs.writeDir(outDir)
end
fs.writeFile(outDir .. "/report.md", text .. "\n")
