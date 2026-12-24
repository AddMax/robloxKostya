-- Тесты схемы профиля: значения по умолчанию, миграция, проверка формы данных.

local Economy = require("../../src/shared/Configs/Economy")
local EcosystemConfig = require("../../src/shared/Configs/Ecosystem")
local ProfileSchema = require("../../src/shared/ProfileSchema")
local TestKit = require("./TestKit")

local NAN = 0 / 0

-- Профиль по умолчанию с одним изменённым полем верхнего уровня
local function withField(key, value)
	local data = ProfileSchema.createDefault()
	data[key] = value
	return data
end

TestKit.group("ProfileSchema.createDefault", function()
	TestKit.test("стартовые значения взяты из конфигов", function()
		local data = ProfileSchema.createDefault()
		TestKit.equal(data.Version, ProfileSchema.CURRENT_VERSION)
		TestKit.equal(data.Coins, Economy.START_COINS)
		TestKit.equal(data.Gems, Economy.START_GEMS)
		TestKit.same(data.Resources, Economy.START_RESOURCES)
		TestKit.same(data.Biomes, { "Forest" })
		TestKit.same(data.Settings, ProfileSchema.DEFAULT_SETTINGS)
	end)

	TestKit.test(
		"стартовые объекты стоят на местах из конфига, uid не повторяются",
		function()
			local data = ProfileSchema.createDefault()
			TestKit.equal(#data.Objects, #EcosystemConfig.STARTER_OBJECTS)
			local seen = {}
			for index, object in data.Objects do
				local starter = EcosystemConfig.STARTER_OBJECTS[index]
				TestKit.equal(object.type, starter.type)
				TestKit.equal(object.x, starter.x)
				TestKit.equal(object.z, starter.z)
				TestKit.equal(object.level, 1)
				TestKit.equal(seen[object.uid], nil, `повтор uid {object.uid}`)
				seen[object.uid] = true
			end
		end
	)

	TestKit.test(
		"каждый вызов даёт независимую изменяемую копию",
		function()
			local first = ProfileSchema.createDefault()
			local second = ProfileSchema.createDefault()
			first.Resources.Seeds += 1
			first.Settings.sound = false
			table.insert(
				first.Objects,
				{ uid = "x", type = "Bush", x = 0, z = 0, rot = 0, level = 1 }
			)
			TestKit.equal(second.Resources.Seeds, Economy.START_RESOURCES.Seeds)
			TestKit.equal(second.Settings.sound, true)
			TestKit.equal(#second.Objects, #EcosystemConfig.STARTER_OBJECTS)
			TestKit.equal(Economy.START_RESOURCES.Seeds, second.Resources.Seeds)
		end
	)

	TestKit.test(
		"профиль по умолчанию проходит проверку",
		function()
			TestKit.isTrue(ProfileSchema.isValid(ProfileSchema.createDefault()))
		end
	)
end)

TestKit.group("ProfileSchema.migrate", function()
	TestKit.test(
		"данные текущей версии возвращаются копией без изменений",
		function()
			local data = ProfileSchema.createDefault()
			data.Coins = 123
			local migrated = ProfileSchema.migrate(data)
			TestKit.same(migrated, data)
			TestKit.isTrue(migrated ~= data, "должна быть копия")
			migrated.Resources.Seeds = 0
			TestKit.equal(data.Resources.Seeds, Economy.START_RESOURCES.Seeds)
		end
	)

	TestKit.test("версия новее текущей — отказ", function()
		TestKit.equal(
			ProfileSchema.migrate(withField("Version", ProfileSchema.CURRENT_VERSION + 1)),
			nil
		)
	end)

	TestKit.test(
		"недопустимая версия или не таблица — отказ",
		function()
			for _, version in { 0, -1, 1.5, NAN, math.huge, "1" } do
				TestKit.equal(
					ProfileSchema.migrate(withField("Version", version)),
					nil,
					`версия {version}`
				)
			end
			TestKit.equal(ProfileSchema.migrate({}), nil, "нет версии")
			TestKit.equal(ProfileSchema.migrate(nil), nil)
			TestKit.equal(ProfileSchema.migrate("data"), nil)
		end
	)
end)

TestKit.group("ProfileSchema.isValid", function()
	TestKit.test("не таблица и чужая версия", function()
		TestKit.isFalse(ProfileSchema.isValid(nil))
		TestKit.isFalse(ProfileSchema.isValid(5))
		TestKit.isFalse(ProfileSchema.isValid({}))
		TestKit.isFalse(ProfileSchema.isValid(withField("Version", 0)))
	end)

	TestKit.test("отсутствующее поле верхнего уровня", function()
		for key in ProfileSchema.createDefault() do
			TestKit.isFalse(ProfileSchema.isValid(withField(key, nil)), key)
		end
	end)

	TestKit.test(
		"валюты: NaN, бесконечность, минус, не число",
		function()
			for _, key in { "Coins", "Gems", "Rebirths" } do
				for _, value in { NAN, math.huge, -1, "10", {} } do
					TestKit.isFalse(ProfileSchema.isValid(withField(key, value)), `{key} = {value}`)
				end
			end
			TestKit.isTrue(ProfileSchema.isValid(withField("Coins", 10.5)), "дробные Coins")
			TestKit.isFalse(
				ProfileSchema.isValid(withField("Rebirths", 1.5)),
				"дробные Rebirths"
			)
		end
	)

	TestKit.test(
		"ресурсы: все три на месте и неотрицательны",
		function()
			TestKit.isFalse(
				ProfileSchema.isValid(withField("Resources", { Seeds = 1, Stones = 1 }))
			)
			TestKit.isFalse(
				ProfileSchema.isValid(
					withField("Resources", { Seeds = 1, Stones = 1, Droplets = -1 })
				)
			)
			TestKit.isFalse(
				ProfileSchema.isValid(
					withField("Resources", { Seeds = 1, Stones = NAN, Droplets = 1 })
				)
			)
			TestKit.isTrue(
				ProfileSchema.isValid(
					withField("Resources", { Seeds = 0, Stones = 0, Droplets = 0 })
				)
			)
		end
	)

	TestKit.test("объекты: массив записей нужной формы", function()
		local good = { uid = "a", type = "Tree", x = -64, z = 32, rot = 0, level = 1 }
		TestKit.isTrue(ProfileSchema.isValid(withField("Objects", {})))
		TestKit.isTrue(ProfileSchema.isValid(withField("Objects", { good })))
		TestKit.isTrue(
			ProfileSchema.isValid(withField("Objects", { good, good })),
			"неизвестные конфигу детали не проверяются"
		)
		for label, broken in
			{
				["нет uid"] = { type = "Tree", x = 0, z = 0, rot = 0, level = 1 },
				["x не число"] = {
					uid = "a",
					type = "Tree",
					x = "0",
					z = 0,
					rot = 0,
					level = 1,
				},
				["x NaN"] = { uid = "a", type = "Tree", x = NAN, z = 0, rot = 0, level = 1 },
				["дробный уровень"] = {
					uid = "a",
					type = "Tree",
					x = 0,
					z = 0,
					rot = 0,
					level = 1.5,
				},
				["не таблица"] = "Tree",
			}
		do
			TestKit.isFalse(ProfileSchema.isValid(withField("Objects", { broken })), label)
		end
		TestKit.isFalse(
			ProfileSchema.isValid(withField("Objects", { first = good })),
			"словарь вместо массива"
		)
		TestKit.isFalse(
			ProfileSchema.isValid(withField("Objects", { [1] = good, [3] = good })),
			"массив с пропуском"
		)
	end)

	TestKit.test("существа: массив записей нужной формы", function()
		local good = { uid = "c1", type = "fox", level = 2, equipped = true }
		TestKit.isTrue(ProfileSchema.isValid(withField("Creatures", { good })))
		TestKit.isFalse(
			ProfileSchema.isValid(
				withField("Creatures", { { uid = "c1", type = "fox", level = 2, equipped = 1 } })
			)
		)
		TestKit.isFalse(
			ProfileSchema.isValid(withField("Creatures", { { uid = "c1", type = "fox" } }))
		)
	end)

	TestKit.test("остальные поля", function()
		TestKit.isFalse(ProfileSchema.isValid(withField("Biomes", { 1 })))
		TestKit.isFalse(ProfileSchema.isValid(withField("Daily", { lastClaimDay = 0 })))
		TestKit.isFalse(ProfileSchema.isValid(withField("Settings", { sound = "on" })))
		TestKit.isFalse(ProfileSchema.isValid(withField("PurchaseIds", { 123 })))
		TestKit.isFalse(ProfileSchema.isValid(withField("Stats", { playTime = -5 })))
		TestKit.isFalse(ProfileSchema.isValid(withField("Quests", { q1 = { progress = 1 } })))
		TestKit.isTrue(
			ProfileSchema.isValid(withField("Quests", { q1 = { progress = 1, isClaimed = false } }))
		)
	end)
end)
