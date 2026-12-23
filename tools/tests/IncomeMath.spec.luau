-- Тесты дохода существ и цен.

local Economy = require("../../src/shared/Configs/Economy")
local Objects = require("../../src/shared/Configs/Objects")
local IncomeMath = require("../../src/shared/Formulas/IncomeMath")
local TestKit = require("./TestKit")

local NAN = 0 / 0

TestKit.group("IncomeMath.creatureIncome", function()
	TestKit.test(
		"первый уровень без перерождений — базовый доход",
		function()
			TestKit.near(IncomeMath.creatureIncome("fox", 1, 0), 5)
			TestKit.near(IncomeMath.creatureIncome("rabbit", 1, 0), 2)
		end
	)

	TestKit.test(
		"каждый уровень прибавляет 25 % базового дохода",
		function()
			TestKit.near(IncomeMath.creatureIncome("fox", 2, 0), 6.25)
			TestKit.near(IncomeMath.creatureIncome("fox", 5, 0), 10)
		end
	)

	TestKit.test("каждое перерождение прибавляет 50 %", function()
		TestKit.near(IncomeMath.creatureIncome("fox", 1, 1), 7.5)
		TestKit.near(IncomeMath.creatureIncome("fox", 2, 2), 12.5)
	end)

	TestKit.test("неизвестный вид — ноль", function()
		TestKit.equal(IncomeMath.creatureIncome("dragon", 1, 0), 0)
	end)

	TestKit.test(
		"уровень ниже первого и NaN считаются первым",
		function()
			for _, level in { 0, -3, NAN } do
				TestKit.near(
					IncomeMath.creatureIncome("fox", level, 0),
					5,
					`уровень {level}`
				)
			end
		end
	)

	TestKit.test(
		"уровень выше максимального считается максимальным",
		function()
			local atMax = IncomeMath.creatureIncome("fox", Economy.CREATURE_MAX_LEVEL, 0)
			TestKit.near(IncomeMath.creatureIncome("fox", 99, 0), atMax)
			TestKit.near(IncomeMath.creatureIncome("fox", math.huge, 0), atMax)
		end
	)

	TestKit.test(
		"отрицательные перерождения и NaN считаются нулём",
		function()
			TestKit.near(IncomeMath.creatureIncome("fox", 1, -4), 5)
			TestKit.near(IncomeMath.creatureIncome("fox", 1, NAN), 5)
		end
	)
end)

TestKit.group("IncomeMath.duplicatesForNextLevel", function()
	TestKit.test(
		"для перехода с уровня N нужно N дубликатов",
		function()
			for level = 1, Economy.CREATURE_MAX_LEVEL - 1 do
				TestKit.equal(IncomeMath.duplicatesForNextLevel(level), level)
			end
		end
	)

	TestKit.test("на максимальном уровне и выше — nil", function()
		TestKit.equal(IncomeMath.duplicatesForNextLevel(Economy.CREATURE_MAX_LEVEL), nil)
		TestKit.equal(IncomeMath.duplicatesForNextLevel(Economy.CREATURE_MAX_LEVEL + 1), nil)
		TestKit.equal(IncomeMath.duplicatesForNextLevel(math.huge), nil)
	end)

	TestKit.test("слияние никогда не бывает бесплатным", function()
		for _, level in { 0, -5, NAN } do
			TestKit.equal(IncomeMath.duplicatesForNextLevel(level), 1, `уровень {level}`)
		end
	end)
end)

TestKit.group("IncomeMath.duplicateSellPrice", function()
	TestKit.test("доход существа за 60 секунд", function()
		TestKit.equal(IncomeMath.duplicateSellPrice("fox"), 300)
		TestKit.equal(IncomeMath.duplicateSellPrice("rabbit"), 120)
	end)

	TestKit.test("неизвестный вид — ноль", function()
		TestKit.equal(IncomeMath.duplicateSellPrice("dragon"), 0)
	end)
end)

TestKit.group("IncomeMath.objectUpgradeCost", function()
	TestKit.test(
		"первое улучшение: сумма ресурсов цены × 20 Coins",
		function()
			TestKit.equal(IncomeMath.objectUpgradeCost("Tree", 1), 200)
			TestKit.equal(IncomeMath.objectUpgradeCost("Bush", 1), 100)
			TestKit.equal(IncomeMath.objectUpgradeCost("Pond", 1), 500)
		end
	)

	TestKit.test(
		"каждый следующий уровень дороже в 2,5 раза с округлением вверх",
		function()
			TestKit.equal(IncomeMath.objectUpgradeCost("Tree", 2), 500)
			TestKit.equal(IncomeMath.objectUpgradeCost("Tree", 3), 1250)
			TestKit.equal(IncomeMath.objectUpgradeCost("Tree", 4), 3125)
			TestKit.equal(IncomeMath.objectUpgradeCost("Pond", 4), 7813)
		end
	)

	TestKit.test("на максимальном уровне и выше — nil", function()
		TestKit.equal(IncomeMath.objectUpgradeCost("Tree", 5), nil)
		TestKit.equal(IncomeMath.objectUpgradeCost("Tree", 99), nil)
		TestKit.equal(IncomeMath.objectUpgradeCost("Cave", 3), nil)
		TestKit.equal(IncomeMath.objectUpgradeCost("Tree", math.huge), nil)
	end)

	TestKit.test("объект с одним уровнем не улучшается", function()
		TestKit.equal(IncomeMath.objectUpgradeCost("Campfire", 1), nil)
		TestKit.equal(IncomeMath.objectUpgradeCost("Trash", 1), nil)
	end)

	TestKit.test("неизвестный объект — nil", function()
		TestKit.equal(IncomeMath.objectUpgradeCost("Spaceship", 1), nil)
	end)

	TestKit.test(
		"уровень ниже первого и NaN считаются первым",
		function()
			for _, level in { 0, -3, NAN } do
				TestKit.equal(
					IncomeMath.objectUpgradeCost("Tree", level),
					200,
					`уровень {level}`
				)
			end
		end
	)

	TestKit.test(
		"улучшение никогда не бесплатное, цена растёт с уровнем",
		function()
			for objectId, config in Objects do
				local previous = 0
				for level = 1, config.maxLevel - 1 do
					local cost = IncomeMath.objectUpgradeCost(objectId, level)
					TestKit.isFinite(cost, `{objectId}, уровень {level}`)
					TestKit.isTrue(cost > previous, `{objectId}, уровень {level}`)
					TestKit.isTrue(cost <= Economy.MAX_COINS, `{objectId}, уровень {level}`)
					previous = cost
				end
			end
		end
	)
end)

TestKit.group("IncomeMath.objectCost", function()
	TestKit.test("первый объект стоит базовую цену", function()
		TestKit.same(IncomeMath.objectCost("Tree", 0), { Seeds = 10 })
		TestKit.same(IncomeMath.objectCost("Pond", 0), { Stones = 15, Droplets = 10 })
	end)

	TestKit.test(
		"каждый следующий дороже в 1,3 раза с округлением вверх",
		function()
			TestKit.same(IncomeMath.objectCost("Tree", 1), { Seeds = 13 })
			TestKit.same(IncomeMath.objectCost("Tree", 2), { Seeds = 17 })
			TestKit.same(IncomeMath.objectCost("Bush", 1), { Seeds = 7 })
			TestKit.same(IncomeMath.objectCost("Pond", 1), { Stones = 20, Droplets = 13 })
		end
	)

	TestKit.test("неизвестный объект — nil", function()
		TestKit.equal(IncomeMath.objectCost("Spaceship", 0), nil)
	end)

	TestKit.test("объект, который не продаётся, — nil", function()
		TestKit.equal(IncomeMath.objectCost("Trash", 0), nil)
	end)

	TestKit.test(
		"отрицательное количество и NaN считаются нулём",
		function()
			TestKit.same(IncomeMath.objectCost("Tree", -7), { Seeds = 10 })
			TestKit.same(IncomeMath.objectCost("Tree", NAN), { Seeds = 10 })
		end
	)

	TestKit.test("цена конечна при любом количестве", function()
		for _, count in { Economy.MAX_OBJECTS, 1e9, math.huge } do
			local cost = IncomeMath.objectCost("Tree", count)
			TestKit.isFinite(cost.Seeds, `количество {count}`)
			TestKit.isTrue(cost.Seeds > 0, `количество {count}`)
		end
	end)

	TestKit.test("цена не убывает с ростом количества", function()
		for objectId, config in Objects do
			if config.purchasable then
				local previous = IncomeMath.objectCost(objectId, 0)
				for count = 1, 60 do
					local current = IncomeMath.objectCost(objectId, count)
					for resource, amount in current do
						TestKit.isTrue(amount >= previous[resource], `{objectId} №{count}`)
					end
					previous = current
				end
			end
		end
	end)

	TestKit.test(
		"результат — новая таблица, а не цена из конфига",
		function()
			local cost = IncomeMath.objectCost("Tree", 0)
			cost.Seeds = 0
			TestKit.equal(Objects.Tree.cost.Seeds, 10)
		end
	)
end)
