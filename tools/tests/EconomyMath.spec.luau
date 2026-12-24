-- Тесты проверок сумм валют и ресурсов.

local EconomyMath = require("../../src/shared/Formulas/EconomyMath")
local TestKit = require("./TestKit")

local NAN = 0 / 0

TestKit.group("EconomyMath.isValidAmount", function()
	TestKit.test(
		"целые неотрицательные числа допустимы",
		function()
			for _, amount in { 0, 1, 50, 1e12 } do
				TestKit.isTrue(EconomyMath.isValidAmount(amount), `сумма {amount}`)
			end
		end
	)

	TestKit.test(
		"минус, дробь, NaN, бесконечность и не число — нет",
		function()
			for _, amount in { -1, 0.5, NAN, math.huge, -math.huge, "5", true, {} } do
				TestKit.isFalse(EconomyMath.isValidAmount(amount), `сумма {amount}`)
			end
			TestKit.isFalse(EconomyMath.isValidAmount(nil), "nil")
		end
	)
end)

TestKit.group("EconomyMath.isValidCost", function()
	TestKit.test(
		"пустая цена и цена из известных ресурсов",
		function()
			TestKit.isTrue(EconomyMath.isValidCost({}))
			TestKit.isTrue(EconomyMath.isValidCost({ Seeds = 10, Stones = 0, Droplets = 3 }))
		end
	)

	TestKit.test(
		"неизвестный ресурс или недопустимая сумма",
		function()
			TestKit.isFalse(
				EconomyMath.isValidCost({ Water = 1 }),
				"Water — параметр, а не ресурс"
			)
			TestKit.isFalse(EconomyMath.isValidCost({ Coins = 1 }))
			TestKit.isFalse(EconomyMath.isValidCost({ Seeds = -1 }))
			TestKit.isFalse(EconomyMath.isValidCost({ Seeds = NAN }))
			TestKit.isFalse(EconomyMath.isValidCost({ Seeds = 1.5 }))
		end
	)
end)

TestKit.group("EconomyMath.canAfford", function()
	local owned = { Seeds = 50, Stones = 20, Droplets = 10 }

	TestKit.test("хватает, в том числе ровно впритык", function()
		TestKit.isTrue(EconomyMath.canAfford(owned, {}))
		TestKit.isTrue(EconomyMath.canAfford(owned, { Seeds = 10 }))
		TestKit.isTrue(EconomyMath.canAfford(owned, { Seeds = 50, Stones = 20, Droplets = 10 }))
	end)

	TestKit.test("не хватает хотя бы одного ресурса", function()
		TestKit.isFalse(EconomyMath.canAfford(owned, { Seeds = 51 }))
		TestKit.isFalse(EconomyMath.canAfford(owned, { Seeds = 10, Droplets = 11 }))
	end)

	TestKit.test("недопустимая цена — отказ", function()
		TestKit.isFalse(EconomyMath.canAfford(owned, { Seeds = NAN }))
		TestKit.isFalse(EconomyMath.canAfford(owned, { Seeds = -5 }))
		TestKit.isFalse(EconomyMath.canAfford(owned, { Water = 1 }))
	end)

	TestKit.test("испорченный запас — отказ", function()
		TestKit.isFalse(
			EconomyMath.canAfford({ Seeds = NAN, Stones = 0, Droplets = 0 }, { Seeds = 1 })
		)
		TestKit.isFalse(EconomyMath.canAfford({ Stones = 5, Droplets = 5 }, { Seeds = 1 }))
	end)
end)
