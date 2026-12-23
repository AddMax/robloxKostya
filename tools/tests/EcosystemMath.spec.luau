-- Тесты расчёта параметров экосистемы.

local EcosystemConfig = require("../../src/shared/Configs/Ecosystem")
local EcosystemMath = require("../../src/shared/Formulas/EcosystemMath")
local TestKit = require("./TestKit")

local NAN = 0 / 0

local function params(overrides)
	local result = table.clone(EcosystemConfig.BASE)
	for param, value in overrides do
		result[param] = value
	end
	return result
end

local function repeated(objectType, count)
	local objects = {}
	for _ = 1, count do
		table.insert(objects, { type = objectType, level = 1 })
	end
	return objects
end

TestKit.group("EcosystemMath.compute", function()
	TestKit.test(
		"пустой участок даёт базовые параметры",
		function()
			TestKit.same(EcosystemMath.compute({}), EcosystemConfig.BASE)
		end
	)

	TestKit.test(
		"результат — новая изменяемая таблица, конфиг не затрагивается",
		function()
			local result = EcosystemMath.compute({})
			result.Water = 5
			TestKit.equal(EcosystemConfig.BASE.Water, 0)
			TestKit.equal(EcosystemMath.compute({}).Water, 0)
		end
	)

	TestKit.test("стартовые объекты нового игрока", function()
		local objects = {}
		for _, objectType in EcosystemConfig.STARTER_OBJECTS do
			table.insert(objects, { type = objectType, level = 1 })
		end
		-- Tree ×2, Rock, Flower
		TestKit.same(EcosystemMath.compute(objects), {
			Water = 0,
			Greenery = 4,
			Shelter = 4,
			Sunlight = 6,
			Flowers = 2,
			Pollution = 0,
		})
	end)

	TestKit.test(
		"объект неизвестного типа пропускается",
		function()
			local result = EcosystemMath.compute({ { type = "Spaceship", level = 1 } })
			TestKit.same(result, EcosystemConfig.BASE)
		end
	)

	TestKit.test("уровень увеличивает вклад объекта", function()
		local result = EcosystemMath.compute({ { type = "Tree", level = 2 } })
		local factor = 1 + EcosystemConfig.LEVEL_EFFECT_STEP
		TestKit.near(result.Greenery, 2 * factor)
		TestKit.near(result.Shelter, 1 * factor)
		TestKit.near(result.Sunlight, 8 - 1 * factor)
	end)

	TestKit.test(
		"уровень ниже первого и NaN считаются первым",
		function()
			for _, level in { 0, -3, NAN } do
				local result = EcosystemMath.compute({ { type = "Tree", level = level } })
				TestKit.near(result.Greenery, 2, `уровень {level}`)
				TestKit.near(result.Sunlight, 7, `уровень {level}`)
			end
		end
	)

	TestKit.test(
		"уровень выше максимального считается максимальным",
		function()
			local atMax = EcosystemMath.compute({ { type = "Tree", level = 5 } })
			local aboveMax = EcosystemMath.compute({ { type = "Tree", level = 99 } })
			TestKit.same(aboveMax, atMax)
		end
	)

	TestKit.test(
		"параметр не превышает верхнюю границу",
		function()
			local result = EcosystemMath.compute(repeated("Pond", 20))
			TestKit.equal(result.Water, EcosystemConfig.PARAM_MAX)
		end
	)

	TestKit.test(
		"параметр не опускается ниже нижней границы",
		function()
			local result = EcosystemMath.compute(repeated("Cave", 10))
			TestKit.equal(result.Sunlight, EcosystemConfig.PARAM_MIN)
		end
	)

	TestKit.test("мусор добавляет загрязнение", function()
		TestKit.equal(EcosystemMath.compute(repeated("Trash", 2)).Pollution, 6)
	end)
end)

TestKit.group("EcosystemMath.attractiveness", function()
	TestKit.test("пустой участок — ноль", function()
		TestKit.equal(EcosystemMath.attractiveness(table.clone(EcosystemConfig.BASE)), 0)
	end)

	TestKit.test("сумма Water, Greenery, Shelter и Flowers", function()
		local value = EcosystemMath.attractiveness(params({
			Water = 1,
			Greenery = 2,
			Shelter = 3,
			Flowers = 4,
		}))
		TestKit.equal(value, 10)
	end)

	TestKit.test("Sunlight не влияет", function()
		local dark = EcosystemMath.attractiveness(params({ Greenery = 5, Sunlight = 0 }))
		local bright = EcosystemMath.attractiveness(params({ Greenery = 5, Sunlight = 20 }))
		TestKit.equal(dark, bright)
	end)

	TestKit.test("загрязнение вычитается с множителем", function()
		local value = EcosystemMath.attractiveness(params({ Greenery = 10, Pollution = 3 }))
		TestKit.equal(value, 10 - 3 * EcosystemConfig.POLLUTION_PENALTY)
	end)

	TestKit.test("не бывает отрицательной", function()
		local value = EcosystemMath.attractiveness(params({ Greenery = 1, Pollution = 20 }))
		TestKit.equal(value, 0)
	end)

	TestKit.test("полностью достроенный участок даёт 80", function()
		local value = EcosystemMath.attractiveness(params({
			Water = 20,
			Greenery = 20,
			Shelter = 20,
			Flowers = 20,
		}))
		TestKit.equal(value, 80)
	end)
end)

TestKit.group("EcosystemMath.meets", function()
	TestKit.test(
		"без требований подходит любой участок",
		function()
			TestKit.isTrue(EcosystemMath.meets({}, params({})))
		end
	)

	TestKit.test("минимум: граница включена", function()
		local requirements = { Greenery = { min = 4 } }
		TestKit.isFalse(EcosystemMath.meets(requirements, params({ Greenery = 3.9 })))
		TestKit.isTrue(EcosystemMath.meets(requirements, params({ Greenery = 4 })))
		TestKit.isTrue(EcosystemMath.meets(requirements, params({ Greenery = 20 })))
	end)

	TestKit.test("максимум: граница включена", function()
		local requirements = { Sunlight = { max = 2 } }
		TestKit.isTrue(EcosystemMath.meets(requirements, params({ Sunlight = 0 })))
		TestKit.isTrue(EcosystemMath.meets(requirements, params({ Sunlight = 2 })))
		TestKit.isFalse(EcosystemMath.meets(requirements, params({ Sunlight = 2.1 })))
	end)

	TestKit.test("минимум и максимум одного параметра", function()
		local requirements = { Sunlight = { min = 3, max = 5 } }
		TestKit.isFalse(EcosystemMath.meets(requirements, params({ Sunlight = 2 })))
		TestKit.isTrue(EcosystemMath.meets(requirements, params({ Sunlight = 4 })))
		TestKit.isFalse(EcosystemMath.meets(requirements, params({ Sunlight = 6 })))
	end)

	TestKit.test("нулевые границы учитываются", function()
		TestKit.isTrue(EcosystemMath.meets({ Water = { min = 0 } }, params({ Water = 0 })))
		TestKit.isFalse(EcosystemMath.meets({ Pollution = { max = 0 } }, params({ Pollution = 1 })))
	end)

	TestKit.test(
		"должны выполняться все требования сразу",
		function()
			local requirements = { Shelter = { min = 4 }, Sunlight = { max = 2 } }
			TestKit.isFalse(
				EcosystemMath.meets(requirements, params({ Shelter = 4, Sunlight = 8 }))
			)
			TestKit.isFalse(
				EcosystemMath.meets(requirements, params({ Shelter = 1, Sunlight = 1 }))
			)
			TestKit.isTrue(EcosystemMath.meets(requirements, params({ Shelter = 4, Sunlight = 2 })))
		end
	)
end)
