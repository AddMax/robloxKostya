-- Тесты описания сети и проверки payload.

local Biomes = require("../../src/shared/Configs/Biomes")
local Network = require("../../src/shared/Network")
local checkPayload = require("../../src/shared/Util/checkPayload")
local TestKit = require("./TestKit")

local NAN = 0 / 0

-- Действия первой версии из раздела 2.5 docs/ARCHITECTURE.md
local EXPECTED_ACTIONS = {
	"PlaceObject",
	"UpgradeObject",
	"RemoveObject",
	"CollectResource",
	"TameCreature",
	"EquipCreature",
	"UnequipCreature",
	"MergeCreatures",
	"SellCreature",
	"OpenBiome",
	"Rebirth",
	"ClaimDaily",
	"ClaimQuest",
	"SetSetting",
	"RequestAdvice",
}

local function withField(base, key, value)
	local copy = table.clone(base)
	copy[key] = value
	return copy
end

TestKit.group("Network: описание", function()
	TestKit.test("описание заморожено", function()
		TestKit.isTrue(table.isfrozen(Network))
		TestKit.isTrue(table.isfrozen(Network.Actions.PlaceObject.fields))
	end)

	TestKit.test(
		"описаны все действия первой версии и только они",
		function()
			local total = 0
			for _ in Network.Actions do
				total += 1
			end
			TestKit.equal(total, #EXPECTED_ACTIONS)
			for _, action in EXPECTED_ACTIONS do
				TestKit.isTrue(Network.Actions[action] ~= nil, action)
			end
		end
	)

	TestKit.test(
		"у каждого действия задан лимит частоты",
		function()
			for action, spec in Network.Actions do
				TestKit.isTrue(spec.rate.count >= 1 and spec.rate.count % 1 == 0, action)
				TestKit.isTrue(spec.rate.perSeconds > 0, action)
			end
		end
	)

	TestKit.test(
		"у каждого поля заданы границы по его виду",
		function()
			for action, spec in Network.Actions do
				for name, field in spec.fields do
					local label = `{action}.{name}`
					if field.kind == "string" then
						TestKit.isTrue(field.maxLength ~= nil and field.maxLength >= 1, label)
					elseif field.kind == "integer" then
						TestKit.isTrue(field.min ~= nil and field.max ~= nil, label)
						TestKit.isTrue(field.min <= field.max, label)
					else
						TestKit.equal(field.kind, "boolean", label)
					end
				end
			end
		end
	)

	TestKit.test(
		"диапазон координат PlaceObject покрывает весь участок",
		function()
			local fields = Network.Actions.PlaceObject.fields
			for id, config in Biomes do
				local bounds = config.bounds
				TestKit.isTrue(fields.x.min <= bounds.minX and bounds.maxX <= fields.x.max, id)
				TestKit.isTrue(fields.z.min <= bounds.minZ and bounds.maxZ <= fields.z.max, id)
			end
		end
	)

	TestKit.test(
		"код равен своему ключу и записан в PascalCase",
		function()
			for _, codes in { Network.ErrorCode, Network.NotifyCode } do
				for key, code in codes do
					TestKit.equal(code, key)
					TestKit.isTrue(string.match(code, "^%u%a+$") ~= nil, code)
				end
			end
		end
	)

	TestKit.test(
		"есть коды всех шагов обработки запроса",
		function()
			for _, code in
				{ "UnknownAction", "RateLimited", "InvalidPayload", "NotLoaded", "Internal" }
			do
				TestKit.equal(Network.ErrorCode[code], code)
			end
		end
	)

	TestKit.test("имена каналов различаются", function()
		local channel = Network.Channel
		TestKit.isTrue(channel.Action ~= channel.State)
		TestKit.isTrue(channel.State ~= channel.Notify)
		TestKit.isTrue(channel.Action ~= channel.Notify)
	end)
end)

TestKit.group("checkPayload", function()
	local placeFields = Network.Actions.PlaceObject.fields
	local validPlace = { type = "Tree", x = 12, z = -8, rot = 0 }
	local uidFields = Network.Actions.TameCreature.fields

	TestKit.test("корректный payload проходит", function()
		TestKit.isTrue(checkPayload(placeFields, validPlace))
		TestKit.isTrue(checkPayload(uidFields, { uid = "c1" }))
		TestKit.isTrue(
			checkPayload(Network.Actions.SetSetting.fields, { key = "sound", value = false })
		)
	end)

	TestKit.test(
		"действие без полей принимает только пустую таблицу",
		function()
			local fields = Network.Actions.Rebirth.fields
			TestKit.isTrue(checkPayload(fields, {}))
			TestKit.isFalse(checkPayload(fields, { extra = 1 }))
			TestKit.isFalse(checkPayload(fields, { 1, 2 }))
		end
	)

	TestKit.test("payload не таблица — отказ", function()
		for _, payload in { "Tree", 5, true } do
			TestKit.isFalse(checkPayload(uidFields, payload), tostring(payload))
		end
		TestKit.isFalse(checkPayload(uidFields, nil), "nil")
		TestKit.isFalse(checkPayload(Network.Actions.Rebirth.fields, nil), "nil без полей")
	end)

	TestKit.test("отсутствующее поле — отказ", function()
		TestKit.isFalse(checkPayload(placeFields, { type = "Tree", x = 12, z = -8 }))
		TestKit.isFalse(checkPayload(uidFields, {}))
	end)

	TestKit.test("лишнее поле — отказ", function()
		TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "price", 0)))
		TestKit.isFalse(checkPayload(uidFields, { uid = "c1", [1] = "c2" }))
	end)

	TestKit.test("неверный тип значения — отказ", function()
		TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "x", "12")))
		TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "type", 7)))
		TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "x", { 12 })))
		TestKit.isFalse(
			checkPayload(Network.Actions.SetSetting.fields, { key = "sound", value = 1 })
		)
	end)

	TestKit.test(
		"NaN, бесконечность и дробное число — отказ",
		function()
			for _, value in { NAN, math.huge, -math.huge, 12.5 } do
				TestKit.isFalse(
					checkPayload(placeFields, withField(validPlace, "x", value)),
					`x = {value}`
				)
			end
		end
	)

	TestKit.test(
		"границы целого включены, выход за них — отказ",
		function()
			local field = placeFields.x
			TestKit.isTrue(checkPayload(placeFields, withField(validPlace, "x", field.min)))
			TestKit.isTrue(checkPayload(placeFields, withField(validPlace, "x", field.max)))
			TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "x", field.min - 1)))
			TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "x", field.max + 1)))
			TestKit.isTrue(checkPayload(placeFields, withField(validPlace, "rot", 3)))
			TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "rot", 4)))
			TestKit.isFalse(checkPayload(placeFields, withField(validPlace, "rot", -1)))
		end
	)

	TestKit.test(
		"пустая и слишком длинная строка — отказ",
		function()
			local maxLength = uidFields.uid.maxLength
			TestKit.isFalse(checkPayload(uidFields, { uid = "" }))
			TestKit.isTrue(checkPayload(uidFields, { uid = string.rep("a", maxLength) }))
			TestKit.isFalse(checkPayload(uidFields, { uid = string.rep("a", maxLength + 1) }))
		end
	)
end)
