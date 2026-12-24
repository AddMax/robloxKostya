-- Тесты путей состояния: чтение, запись и связь путей для подписчиков.

local StatePath = require("../../src/shared/Util/StatePath")
local TestKit = require("./TestKit")

TestKit.group("StatePath.split", function()
	TestKit.test("пустой путь — без сегментов", function()
		TestKit.same(StatePath.split(""), {})
	end)

	TestKit.test("сегменты разделяются точкой", function()
		TestKit.same(StatePath.split("Coins"), { "Coins" })
		TestKit.same(StatePath.split("Plots.3.ownerUserId"), { "Plots", "3", "ownerUserId" })
	end)
end)

TestKit.group("StatePath.get", function()
	local state = { Coins = 5, Resources = { Seeds = 50 }, Plots = { ["3"] = { ownerUserId = 7 } } }

	TestKit.test("пустой путь — всё состояние", function()
		TestKit.equal(StatePath.get(state, ""), state)
	end)

	TestKit.test("значение на любой глубине", function()
		TestKit.equal(StatePath.get(state, "Coins"), 5)
		TestKit.equal(StatePath.get(state, "Resources.Seeds"), 50)
		TestKit.equal(StatePath.get(state, "Plots.3.ownerUserId"), 7)
	end)

	TestKit.test("несуществующий путь — nil", function()
		TestKit.equal(StatePath.get(state, "Gems"), nil)
		TestKit.equal(StatePath.get(state, "Plots.4.ownerUserId"), nil)
		TestKit.equal(StatePath.get(state, "Coins.value"), nil, "сквозь число")
		TestKit.equal(StatePath.get(nil, "Coins"), nil, "состояния ещё нет")
		TestKit.equal(StatePath.get(nil, ""), nil)
	end)
end)

TestKit.group("StatePath.set", function()
	TestKit.test("замена значения", function()
		local state = { Coins = 5, Resources = { Seeds = 50, Stones = 20 } }
		TestKit.isTrue(StatePath.set(state, "Coins", 6))
		TestKit.isTrue(StatePath.set(state, "Resources.Seeds", 40))
		TestKit.same(state, { Coins = 6, Resources = { Seeds = 40, Stones = 20 } })
	end)

	TestKit.test(
		"недостающие промежуточные таблицы создаются",
		function()
			local state = {}
			TestKit.isTrue(StatePath.set(state, "Plots.3", { ownerUserId = 7 }))
			TestKit.same(state, { Plots = { ["3"] = { ownerUserId = 7 } } })
		end
	)

	TestKit.test("nil удаляет ключ", function()
		local state = { Plots = { ["3"] = { ownerUserId = 7 }, ["4"] = { ownerUserId = 8 } } }
		TestKit.isTrue(StatePath.set(state, "Plots.3", nil))
		TestKit.same(state, { Plots = { ["4"] = { ownerUserId = 8 } } })
	end)

	TestKit.test("пустой путь и пустой сегмент — отказ", function()
		local state = { Coins = 5 }
		TestKit.isFalse(StatePath.set(state, "", {}))
		TestKit.isFalse(StatePath.set(state, "Resources..Seeds", 1))
		TestKit.isFalse(StatePath.set(state, ".Coins", 1))
		TestKit.same(state, { Coins = 5 })
	end)

	TestKit.test(
		"путь сквозь значение, которое не таблица, — отказ без изменений",
		function()
			local state = { Coins = 5, Resources = { Seeds = 50 } }
			TestKit.isFalse(StatePath.set(state, "Coins.value", 1))
			TestKit.isFalse(StatePath.set(state, "Resources.Seeds.amount.deep", 1))
			TestKit.same(state, { Coins = 5, Resources = { Seeds = 50 } })
		end
	)
end)

TestKit.group("StatePath.isRelated", function()
	TestKit.test("совпадающие пути", function()
		TestKit.isTrue(StatePath.isRelated("Coins", "Coins"))
	end)

	TestKit.test(
		"изменение внутри наблюдаемого и выше него",
		function()
			TestKit.isTrue(StatePath.isRelated("Resources.Seeds", "Resources"))
			TestKit.isTrue(StatePath.isRelated("Resources", "Resources.Seeds"))
		end
	)

	TestKit.test("пустой путь связан с любым", function()
		TestKit.isTrue(StatePath.isRelated("", "Coins"))
		TestKit.isTrue(StatePath.isRelated("Resources.Seeds", ""))
	end)

	TestKit.test(
		"соседние и похожие по началу имени пути не связаны",
		function()
			TestKit.isFalse(StatePath.isRelated("Resources.Seeds", "Resources.Stones"))
			TestKit.isFalse(StatePath.isRelated("Coins", "Gems"))
			TestKit.isFalse(StatePath.isRelated("Plots.1", "Plots.12"))
		end
	)
end)
