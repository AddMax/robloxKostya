-- Проверка целостности конфигов: ссылки между таблицами, диапазоны, полнота.

local Biomes = require("../../src/shared/Configs/Biomes")
local Creatures = require("../../src/shared/Configs/Creatures")
local Economy = require("../../src/shared/Configs/Economy")
local EcosystemConfig = require("../../src/shared/Configs/Ecosystem")
local Objects = require("../../src/shared/Configs/Objects")
local PlacementMath = require("../../src/shared/Formulas/PlacementMath")
local PlotConfig = require("../../src/shared/Configs/Plot")
local SpawnConfig = require("../../src/shared/Configs/Spawn")
local TestKit = require("./TestKit")

local RESOURCES = { Seeds = true, Stones = true, Droplets = true }

local function count(dictionary)
	local total = 0
	for _ in dictionary do
		total += 1
	end
	return total
end

TestKit.group("Конфиги: общее", function()
	TestKit.test(
		"все конфиги заморожены вместе с вложенными таблицами",
		function()
			for name, config in
				{
					Biomes = Biomes,
					Creatures = Creatures,
					Economy = Economy,
					Ecosystem = EcosystemConfig,
					Objects = Objects,
					Plot = PlotConfig,
					Spawn = SpawnConfig,
				}
			do
				TestKit.isTrue(table.isfrozen(config), name)
			end
			TestKit.isTrue(
				table.isfrozen(Creatures.fox.requirements),
				"вложенная таблица"
			)
			TestKit.isTrue(table.isfrozen(Objects.Tree.cost), "вложенная таблица")
		end
	)
end)

TestKit.group("Конфиги: Creatures", function()
	TestKit.test("31 вид", function()
		TestKit.equal(count(Creatures), 31)
	end)

	TestKit.test("идентификатор в lower_snake_case", function()
		for id in Creatures do
			TestKit.isTrue(string.match(id, "^[a-z][a-z0-9_]*$") ~= nil, id)
		end
	end)

	TestKit.test("редкость есть в весах спавна", function()
		for id, config in Creatures do
			TestKit.isTrue(SpawnConfig.RARITY_WEIGHT[config.rarity] ~= nil, id)
		end
	end)

	TestKit.test(
		"у вида есть хотя бы один существующий биом",
		function()
			for id, config in Creatures do
				TestKit.isTrue(#config.biomes >= 1, id)
				for _, biome in config.biomes do
					TestKit.isTrue(Biomes[biome] ~= nil, `{id}: {biome}`)
				end
			end
		end
	)

	TestKit.test("базовый доход положителен", function()
		for id, config in Creatures do
			TestKit.isTrue(config.baseIncome > 0, id)
		end
	end)

	TestKit.test(
		"требования ссылаются на параметры экосистемы и достижимы",
		function()
			for id, config in Creatures do
				for param, bound in config.requirements do
					local label = `{id}: {param}`
					TestKit.isTrue(EcosystemConfig.BASE[param] ~= nil, label)
					TestKit.isTrue(bound.min ~= nil or bound.max ~= nil, label)
					local minimum = bound.min or EcosystemConfig.PARAM_MIN
					local maximum = bound.max or EcosystemConfig.PARAM_MAX
					TestKit.isTrue(minimum <= maximum, label)
					TestKit.isTrue(minimum <= EcosystemConfig.PARAM_MAX, label)
					TestKit.isTrue(maximum >= EcosystemConfig.PARAM_MIN, label)
				end
			end
		end
	)
end)

TestKit.group("Конфиги: Objects", function()
	TestKit.test("биом объекта существует", function()
		for id, config in Objects do
			TestKit.isTrue(Biomes[config.biome] ~= nil, id)
		end
	end)

	TestKit.test(
		"цена — положительные целые количества существующих ресурсов",
		function()
			for id, config in Objects do
				for resource, amount in config.cost do
					TestKit.isTrue(RESOURCES[resource] == true, `{id}: {resource}`)
					TestKit.isTrue(amount > 0 and amount % 1 == 0, `{id}: {resource}`)
				end
			end
		end
	)

	TestKit.test("продаваемый объект не бесплатный", function()
		for id, config in Objects do
			if config.purchasable then
				TestKit.isTrue(next(config.cost) ~= nil, id)
			end
		end
	end)

	TestKit.test(
		"объект меняет хотя бы один существующий параметр",
		function()
			for id, config in Objects do
				TestKit.isTrue(next(config.effect) ~= nil, id)
				for param, amount in config.effect do
					TestKit.isTrue(EcosystemConfig.BASE[param] ~= nil, `{id}: {param}`)
					TestKit.isTrue(amount ~= 0, `{id}: {param}`)
				end
			end
		end
	)

	TestKit.test(
		"максимальный уровень — целое число не меньше 1",
		function()
			for id, config in Objects do
				TestKit.isTrue(config.maxLevel >= 1 and config.maxLevel % 1 == 0, id)
			end
		end
	)

	TestKit.test(
		"размер на сетке — целое число клеток не меньше 1",
		function()
			for id, config in Objects do
				for _, cells in { config.size.x, config.size.z } do
					TestKit.isTrue(cells >= 1 and cells % 1 == 0, id)
				end
			end
		end
	)

	TestKit.test("объект помещается в зону биома", function()
		for id, config in Objects do
			local largest = math.max(config.size.x, config.size.z) * PlotConfig.GRID_SIZE
			for biomeId, biome in Biomes do
				local bounds = biome.bounds
				TestKit.isTrue(largest <= bounds.maxX - bounds.minX, `{id} в {biomeId}`)
				TestKit.isTrue(largest <= bounds.maxZ - bounds.minZ, `{id} в {biomeId}`)
			end
		end
	end)

	TestKit.test(
		"стартовые объекты существуют и стоят в стартовом биоме",
		function()
			for _, starter in EcosystemConfig.STARTER_OBJECTS do
				local id = starter.type
				TestKit.isTrue(Objects[id] ~= nil, id)
				TestKit.equal(Biomes[Objects[id].biome].order, 1, id)
			end
		end
	)

	TestKit.test(
		"стартовые объекты встают на участок нового игрока без пересечений",
		function()
			local placed = {}
			for index, starter in EcosystemConfig.STARTER_OBJECTS do
				local ok, reason = PlacementMath.canPlace(
					starter.type,
					starter.x,
					starter.z,
					starter.rot,
					placed,
					{ Forest = true }
				)
				TestKit.equal(reason, nil, `№{index} {starter.type}`)
				TestKit.isTrue(ok, `№{index} {starter.type}`)
				table.insert(placed, {
					uid = `s{index}`,
					type = starter.type,
					x = starter.x,
					z = starter.z,
					rot = starter.rot,
					level = 1,
				})
			end
		end
	)
end)

TestKit.group("Конфиги: Biomes", function()
	TestKit.test(
		"порядок открытия — от 1 без пропусков и повторов",
		function()
			local byOrder = {}
			for id, config in Biomes do
				TestKit.equal(byOrder[config.order], nil, `повтор порядка у {id}`)
				byOrder[config.order] = id
			end
			TestKit.equal(#byOrder, count(Biomes))
		end
	)

	TestKit.test(
		"стартовый биом бесплатный, остальные дорожают по порядку",
		function()
			local byOrder = {}
			for _, config in Biomes do
				byOrder[config.order] = config.price
			end
			TestKit.equal(byOrder[1], 0)
			for order = 2, #byOrder do
				TestKit.isTrue(byOrder[order] > byOrder[order - 1], `биом №{order}`)
			end
		end
	)

	TestKit.test(
		"границы зон непустые и кратны шагу сетки",
		function()
			TestKit.isTrue(PlotConfig.GRID_SIZE > 0)
			for id, config in Biomes do
				local bounds = config.bounds
				TestKit.isTrue(bounds.minX < bounds.maxX and bounds.minZ < bounds.maxZ, id)
				for _, edge in { bounds.minX, bounds.maxX, bounds.minZ, bounds.maxZ } do
					TestKit.equal(edge % PlotConfig.GRID_SIZE, 0, id)
				end
			end
		end
	)

	TestKit.test("зоны биомов не пересекаются", function()
		for firstId, first in Biomes do
			for secondId, second in Biomes do
				if firstId < secondId then
					local a, b = first.bounds, second.bounds
					local overlapsX = a.minX < b.maxX and b.minX < a.maxX
					local overlapsZ = a.minZ < b.maxZ and b.minZ < a.maxZ
					TestKit.isFalse(overlapsX and overlapsZ, `{firstId} и {secondId}`)
				end
			end
		end
	end)

	TestKit.test(
		"каждый следующий биом граничит с предыдущим стороной",
		function()
			local byOrder = {}
			for id, config in Biomes do
				byOrder[config.order] = { id = id, bounds = config.bounds }
			end
			for order = 2, #byOrder do
				local a, b = byOrder[order - 1].bounds, byOrder[order].bounds
				local sharedX = math.min(a.maxX, b.maxX) - math.max(a.minX, b.minX)
				local sharedZ = math.min(a.maxZ, b.maxZ) - math.max(a.minZ, b.minZ)
				local touchesByX = (a.maxX == b.minX or b.maxX == a.minX) and sharedZ > 0
				local touchesByZ = (a.maxZ == b.minZ or b.maxZ == a.minZ) and sharedX > 0
				TestKit.isTrue(touchesByX or touchesByZ, byOrder[order].id)
			end
		end
	)

	TestKit.test("цены не превышают лимит Coins", function()
		for id, config in Biomes do
			TestKit.isTrue(config.price <= Economy.MAX_COINS, id)
		end
	end)
end)

TestKit.group("Конфиги: Ecosystem, Spawn, Economy", function()
	TestKit.test("базовые параметры лежат в границах", function()
		TestKit.equal(count(EcosystemConfig.BASE), 6)
		for param, value in EcosystemConfig.BASE do
			TestKit.isTrue(value >= EcosystemConfig.PARAM_MIN, param)
			TestKit.isTrue(value <= EcosystemConfig.PARAM_MAX, param)
		end
	end)

	TestKit.test(
		"состав привлекательности — существующие параметры без Sunlight",
		function()
			for _, param in EcosystemConfig.ATTRACTIVE_PARAMS do
				TestKit.isTrue(EcosystemConfig.BASE[param] ~= nil, param)
				TestKit.isTrue(param ~= "Sunlight" and param ~= "Pollution", param)
			end
		end
	)

	TestKit.test(
		"у каждой редкости из порядка выбора есть положительный вес",
		function()
			TestKit.equal(#SpawnConfig.RARITY_ORDER, count(SpawnConfig.RARITY_WEIGHT))
			for _, rarity in SpawnConfig.RARITY_ORDER do
				TestKit.isTrue(SpawnConfig.RARITY_WEIGHT[rarity] > 0, rarity)
			end
		end
	)

	TestKit.test(
		"вероятности прихода — в диапазоне от 0 до 1",
		function()
			TestKit.isTrue(SpawnConfig.SPAWN_CHANCE_BASE >= 0)
			TestKit.isTrue(SpawnConfig.SPAWN_CHANCE_BASE <= SpawnConfig.SPAWN_CHANCE_MAX)
			TestKit.isTrue(SpawnConfig.SPAWN_CHANCE_MAX <= 1)
		end
	)

	TestKit.test(
		"стартовые значения не превышают лимиты",
		function()
			TestKit.isTrue(Economy.START_COINS <= Economy.MAX_COINS)
			TestKit.isTrue(Economy.START_GEMS <= Economy.MAX_GEMS)
			for resource, amount in Economy.START_RESOURCES do
				TestKit.isTrue(RESOURCES[resource] == true, resource)
				TestKit.isTrue(amount >= 0 and amount <= Economy.MAX_RESOURCE, resource)
			end
		end
	)

	TestKit.test("стартовых объектов меньше лимита", function()
		TestKit.isTrue(#EcosystemConfig.STARTER_OBJECTS <= Economy.MAX_OBJECTS)
	end)
end)
