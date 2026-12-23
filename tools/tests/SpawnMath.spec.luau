-- Тесты прихода диких существ: вероятность, отбор видов, выбор редкости и вида.

local Creatures = require("../../src/shared/Configs/Creatures")
local EcosystemConfig = require("../../src/shared/Configs/Ecosystem")
local SpawnConfig = require("../../src/shared/Configs/Spawn")
local SpawnMath = require("../../src/shared/Formulas/SpawnMath")
local TestKit = require("./TestKit")

local NAN = 0 / 0

local ALL_BIOMES = {
	Forest = true,
	Pond = true,
	Meadow = true,
	Cave = true,
	Beach = true,
	NightForest = true,
}

local function params(overrides)
	local result = table.clone(EcosystemConfig.BASE)
	for param, value in overrides do
		result[param] = value
	end
	return result
end

-- Параметры участка нового игрока: Tree ×2, Rock, Flower
local STARTER = params({ Greenery = 4, Shelter = 4, Sunlight = 6, Flowers = 2 })

TestKit.group("SpawnMath.spawnChance", function()
	TestKit.test(
		"нулевая привлекательность даёт базовую вероятность",
		function()
			TestKit.near(SpawnMath.spawnChance(0), 0.08)
		end
	)

	TestKit.test(
		"растёт на 0,004 за единицу привлекательности",
		function()
			TestKit.near(SpawnMath.spawnChance(10), 0.12)
			TestKit.near(SpawnMath.spawnChance(27), 0.188)
		end
	)

	TestKit.test("ограничена сверху 0,40", function()
		TestKit.near(SpawnMath.spawnChance(80), 0.40)
		TestKit.near(SpawnMath.spawnChance(1000), 0.40)
		TestKit.near(SpawnMath.spawnChance(math.huge), 0.40)
	end)

	TestKit.test("не бывает отрицательной", function()
		TestKit.equal(SpawnMath.spawnChance(-1000), 0)
		TestKit.equal(SpawnMath.spawnChance(-math.huge), 0)
	end)

	TestKit.test("NaN даёт ноль", function()
		TestKit.equal(SpawnMath.spawnChance(NAN), 0)
	end)
end)

TestKit.group("SpawnMath.isEligible", function()
	TestKit.test("неизвестный вид не подходит", function()
		TestKit.isFalse(SpawnMath.isEligible("dragon", STARTER, ALL_BIOMES))
	end)

	TestKit.test("биом открыт и требования выполнены", function()
		TestKit.isTrue(SpawnMath.isEligible("rabbit", STARTER, { Forest = true }))
	end)

	TestKit.test(
		"достаточно одного открытого биома из нескольких",
		function()
			TestKit.isTrue(SpawnMath.isEligible("rabbit", STARTER, { Meadow = true }))
		end
	)

	TestKit.test("ни один биом вида не открыт", function()
		TestKit.isFalse(SpawnMath.isEligible("rabbit", STARTER, { Pond = true }))
		TestKit.isFalse(SpawnMath.isEligible("rabbit", STARTER, {}))
	end)

	TestKit.test("требования не выполнены", function()
		local bare = params({})
		TestKit.isFalse(SpawnMath.isEligible("rabbit", bare, { Forest = true }))
	end)

	TestKit.test("требование-максимум: сове нужна тень", function()
		TestKit.isFalse(SpawnMath.isEligible("owl", STARTER, { Forest = true }))
		local shaded = params({ Shelter = 4, Sunlight = 2 })
		TestKit.isTrue(SpawnMath.isEligible("owl", shaded, { Forest = true }))
	end)
end)

TestKit.group("SpawnMath.eligibleByRarity", function()
	TestKit.test("на пустом участке никто не приходит", function()
		TestKit.same(SpawnMath.eligibleByRarity(params({}), { Forest = true }), {})
	end)

	TestKit.test("без открытых биомов никто не приходит", function()
		TestKit.same(SpawnMath.eligibleByRarity(STARTER, {}), {})
	end)

	TestKit.test("стартовый участок: два Common и одно Rare", function()
		TestKit.same(SpawnMath.eligibleByRarity(STARTER, { Forest = true }), {
			Common = { "rabbit", "squirrel" },
			Rare = { "fox" },
		})
	end)

	TestKit.test(
		"каждый вид в результате действительно подходит и стоит в своей редкости",
		function()
			local rich = params({ Water = 20, Greenery = 20, Shelter = 20, Flowers = 20 })
			local result = SpawnMath.eligibleByRarity(rich, ALL_BIOMES)
			local count = 0
			for rarity, list in result do
				for _, id in list do
					count += 1
					TestKit.equal(Creatures[id].rarity, rarity, id)
					TestKit.isTrue(SpawnMath.isEligible(id, rich, ALL_BIOMES), id)
				end
			end
			TestKit.isTrue(count > 0, "список не пуст")
		end
	)

	TestKit.test(
		"порядок видов внутри редкости постоянный",
		function()
			local rich = params({ Water = 20, Greenery = 20, Shelter = 20, Flowers = 20 })
			for _, list in SpawnMath.eligibleByRarity(rich, ALL_BIOMES) do
				local sorted = table.clone(list)
				table.sort(sorted)
				TestKit.same(list, sorted)
			end
		end
	)
end)

TestKit.group("SpawnMath.rarityWeight", function()
	TestKit.test("без серии Common веса равны конфигу", function()
		for rarity, weight in SpawnConfig.RARITY_WEIGHT do
			TestKit.near(SpawnMath.rarityWeight(rarity, 0), weight, rarity)
		end
	end)

	TestKit.test("вес Common не зависит от серии", function()
		TestKit.equal(SpawnMath.rarityWeight("Common", 50), 100)
	end)

	TestKit.test(
		"каждое Common подряд добавляет 40 % к весу редких",
		function()
			TestKit.near(SpawnMath.rarityWeight("Rare", 1), 2.1)
			TestKit.near(SpawnMath.rarityWeight("Rare", 5), 4.5)
			TestKit.near(SpawnMath.rarityWeight("Legendary", 10), 1.25)
		end
	)

	TestKit.test("множитель не превышает ×10", function()
		TestKit.near(SpawnMath.rarityWeight("Rare", 22), 14.7)
		TestKit.near(SpawnMath.rarityWeight("Rare", 23), 15)
		TestKit.near(SpawnMath.rarityWeight("Rare", 1000), 15)
		TestKit.near(SpawnMath.rarityWeight("Rare", math.huge), 15)
	end)

	TestKit.test(
		"отрицательная серия и NaN считаются нулём",
		function()
			TestKit.near(SpawnMath.rarityWeight("Rare", -10), 1.5)
			TestKit.near(SpawnMath.rarityWeight("Rare", NAN), 1.5)
		end
	)
end)

TestKit.group("SpawnMath.pick", function()
	local commonOnly = { Common = { "rabbit", "squirrel" } }
	local commonAndRare = { Common = { "rabbit", "squirrel" }, Rare = { "fox" } }

	TestKit.test("нет подходящих видов — nil", function()
		TestKit.equal(SpawnMath.pick({}, 0, 0.5, 0.5), nil)
	end)

	TestKit.test(
		"второй бросок выбирает вид внутри редкости равновероятно",
		function()
			TestKit.equal(SpawnMath.pick(commonOnly, 0, 0, 0), "rabbit")
			TestKit.equal(SpawnMath.pick(commonOnly, 0, 0, 0.49), "rabbit")
			TestKit.equal(SpawnMath.pick(commonOnly, 0, 0, 0.5), "squirrel")
			TestKit.equal(SpawnMath.pick(commonOnly, 0, 0, 0.999), "squirrel")
		end
	)

	TestKit.test(
		"первый бросок выбирает редкость по весам",
		function()
			-- Веса: Common 100, Rare 1,5; граница между ними — 100 / 101,5 ≈ 0,9852
			TestKit.equal(SpawnMath.pick(commonAndRare, 0, 0, 0), "rabbit")
			TestKit.equal(SpawnMath.pick(commonAndRare, 0, 0.98, 0), "rabbit")
			TestKit.equal(SpawnMath.pick(commonAndRare, 0, 0.99, 0), "fox")
		end
	)

	TestKit.test("защита от невезения сдвигает границу", function()
		-- После 23 Common подряд: Common 100, Rare 15; граница — 100 / 115 ≈ 0,8696
		TestKit.equal(SpawnMath.pick(commonAndRare, 0, 0.9, 0), "rabbit")
		TestKit.equal(SpawnMath.pick(commonAndRare, 23, 0.9, 0), "fox")
	end)

	TestKit.test(
		"редкости без подходящих видов в выборе не участвуют",
		function()
			local epicOnly = { Epic = { "deer" } }
			for _, roll in { 0, 0.5, 0.999 } do
				TestKit.equal(SpawnMath.pick(epicOnly, 0, roll, 0), "deer", `бросок {roll}`)
			end
		end
	)

	TestKit.test(
		"бросок у верхней границы даёт самую редкую из доступных",
		function()
			local eligible = { Common = { "rabbit" }, Rare = { "fox" }, Legendary = { "lotus" } }
			TestKit.equal(SpawnMath.pick(eligible, 0, 0.999999, 0), "lotus")
		end
	)

	TestKit.test(
		"результат всегда из переданных списков",
		function()
			local allowed = { rabbit = true, squirrel = true, fox = true }
			for step = 0, 99 do
				local id =
					SpawnMath.pick(commonAndRare, step % 30, step / 100, (step * 37 % 100) / 100)
				TestKit.isTrue(allowed[id], `шаг {step}`)
			end
		end
	)

	TestKit.test(
		"одинаковый вход даёт одинаковый результат",
		function()
			local first = SpawnMath.pick(commonAndRare, 3, 0.42, 0.77)
			TestKit.equal(SpawnMath.pick(commonAndRare, 3, 0.42, 0.77), first)
		end
	)
end)
