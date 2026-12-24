-- Тесты проверки места для объекта: сетка, границы биомов, пересечения.

local Network = require("../../src/shared/Network")
local PlacementMath = require("../../src/shared/Formulas/PlacementMath")
local TestKit = require("./TestKit")

local NAN = 0 / 0

-- Forest занимает x от −96 до −32 и z от 0 до 64; Pond — соседняя зона с x от −32 до 32
local FOREST_ONLY = { Forest = true }
local FOREST_AND_POND = { Forest = true, Pond = true }

local function placedAt(objectType, x, z)
	return { uid = "o1", type = objectType, x = x, z = z, rot = 0, level = 1 }
end

local function expectRejected(expectedError, objectId, x, z, rot, placed, openBiomes, label)
	local ok, reason = PlacementMath.canPlace(objectId, x, z, rot, placed, openBiomes)
	TestKit.isFalse(ok, label)
	TestKit.equal(reason, expectedError, label)
end

local function expectAllowed(objectId, x, z, rot, placed, openBiomes, label)
	local ok, reason = PlacementMath.canPlace(objectId, x, z, rot, placed, openBiomes)
	TestKit.equal(reason, nil, label)
	TestKit.isTrue(ok, label)
end

TestKit.group("PlacementMath.footprint", function()
	TestKit.test(
		"размер в studs — клетки, умноженные на шаг сетки",
		function()
			TestKit.same({ PlacementMath.footprint("Tree", 0) }, { 4, 4 })
			TestKit.same({ PlacementMath.footprint("Bush", 0) }, { 2, 2 })
			TestKit.same({ PlacementMath.footprint("Pond", 0) }, { 6, 6 })
		end
	)

	TestKit.test("допустимы повороты от 0 до 3", function()
		for rot = 0, 3 do
			TestKit.same({ PlacementMath.footprint("Tree", rot) }, { 4, 4 }, `поворот {rot}`)
		end
	end)

	TestKit.test("недопустимый поворот — nil", function()
		for _, rot in { -1, 4, 0.5, NAN, math.huge } do
			TestKit.equal(PlacementMath.footprint("Tree", rot), nil, `поворот {rot}`)
		end
	end)

	TestKit.test("неизвестный объект — nil", function()
		TestKit.equal(PlacementMath.footprint("Spaceship", 0), nil)
	end)
end)

TestKit.group("PlacementMath.biomeAt", function()
	TestKit.test("точка внутри зоны", function()
		TestKit.equal(PlacementMath.biomeAt(-48, 24), "Forest")
		TestKit.equal(PlacementMath.biomeAt(0, 24), "Pond")
		TestKit.equal(PlacementMath.biomeAt(64, 24), "Meadow")
		TestKit.equal(PlacementMath.biomeAt(64, -24), "Cave")
		TestKit.equal(PlacementMath.biomeAt(0, -24), "Beach")
		TestKit.equal(PlacementMath.biomeAt(-48, -24), "NightForest")
	end)

	TestKit.test(
		"нижняя граница зоны включена, верхняя — нет",
		function()
			TestKit.equal(PlacementMath.biomeAt(-96, 0), "Forest")
			TestKit.equal(PlacementMath.biomeAt(-32, 0), "Pond")
			TestKit.equal(PlacementMath.biomeAt(-32.001, 0), "Forest")
			TestKit.equal(PlacementMath.biomeAt(-48, -0.001), "NightForest")
		end
	)

	TestKit.test("точка вне участка — nil", function()
		TestKit.equal(PlacementMath.biomeAt(96, 24), nil)
		TestKit.equal(PlacementMath.biomeAt(-96.001, 24), nil)
		TestKit.equal(PlacementMath.biomeAt(0, 64), nil)
		TestKit.equal(PlacementMath.biomeAt(0, -64.001), nil)
		TestKit.equal(PlacementMath.biomeAt(1e6, 1e6), nil)
		TestKit.equal(PlacementMath.biomeAt(NAN, 0), nil)
	end)
end)

TestKit.group("PlacementMath.canPlace", function()
	TestKit.test("свободное место в открытом биоме", function()
		expectAllowed("Tree", -48, 24, 0, {}, FOREST_ONLY)
	end)

	TestKit.test("неизвестный объект", function()
		expectRejected("UnknownId", "Spaceship", -48, 24, 0, {}, FOREST_ONLY)
	end)

	TestKit.test("координата не на сетке", function()
		for _, x in { -47, -48.5, NAN, math.huge, -math.huge } do
			expectRejected("InvalidPosition", "Tree", x, 24, 0, {}, FOREST_ONLY, `x = {x}`)
			expectRejected("InvalidPosition", "Tree", -48, x, 0, {}, FOREST_ONLY, `z = {x}`)
		end
	end)

	TestKit.test("недопустимый поворот", function()
		for _, rot in { -1, 4, 1.5, NAN } do
			expectRejected(
				"InvalidPosition",
				"Tree",
				-48,
				24,
				rot,
				{},
				FOREST_ONLY,
				`поворот {rot}`
			)
		end
	end)

	TestKit.test(
		"объект вплотную к краю участка помещается",
		function()
			expectAllowed("Tree", -96, 0, 0, {}, FOREST_ONLY, "ближний угол")
			expectAllowed("Tree", -96, 60, 0, {}, FOREST_ONLY, "дальний край по z")
		end
	)

	TestKit.test(
		"объект за краем участка или выступающий за него",
		function()
			expectRejected(
				"InvalidPosition",
				"Tree",
				-100,
				24,
				0,
				{},
				FOREST_ONLY,
				"целиком снаружи"
			)
			expectRejected(
				"InvalidPosition",
				"Tree",
				-98,
				24,
				0,
				{},
				FOREST_ONLY,
				"выступает по x"
			)
			expectRejected(
				"InvalidPosition",
				"Tree",
				-96,
				62,
				0,
				{},
				FOREST_ONLY,
				"выступает по z"
			)
			expectRejected("InvalidPosition", "Tree", 400, 400, 0, {}, FOREST_ONLY, "далеко")
		end
	)

	TestKit.test("биом самого объекта закрыт", function()
		expectRejected("BiomeLocked", "Pond", -48, 24, 0, {}, FOREST_ONLY)
		expectAllowed("Pond", -48, 24, 0, {}, FOREST_AND_POND)
	end)

	TestKit.test("место в закрытом биоме", function()
		expectRejected("BiomeLocked", "Tree", 0, 24, 0, {}, FOREST_ONLY)
		expectAllowed("Tree", 0, 24, 0, {}, FOREST_AND_POND)
	end)

	TestKit.test(
		"объект на стыке открытого и закрытого биома",
		function()
			expectRejected("BiomeLocked", "Tree", -34, 24, 0, {}, FOREST_ONLY)
			expectAllowed("Tree", -34, 24, 0, {}, FOREST_AND_POND)
		end
	)

	TestKit.test("без открытых биомов ставить нельзя", function()
		expectRejected("BiomeLocked", "Tree", -48, 24, 0, {}, {})
	end)

	TestKit.test("пересечение с другим объектом", function()
		local placed = { placedAt("Tree", -48, 24) }
		expectRejected(
			"PositionOccupied",
			"Tree",
			-48,
			24,
			0,
			placed,
			FOREST_ONLY,
			"то же место"
		)
		expectRejected(
			"PositionOccupied",
			"Tree",
			-46,
			26,
			0,
			placed,
			FOREST_ONLY,
			"частично"
		)
		expectRejected(
			"PositionOccupied",
			"Tree",
			-50,
			22,
			0,
			placed,
			FOREST_ONLY,
			"частично"
		)
		expectRejected("PositionOccupied", "Bush", -46, 26, 0, placed, FOREST_ONLY, "внутри")
		expectRejected(
			"PositionOccupied",
			"Pond",
			-50,
			22,
			0,
			placed,
			FOREST_AND_POND,
			"накрывает"
		)
	end)

	TestKit.test(
		"объекты вплотную друг к другу не пересекаются",
		function()
			local placed = { placedAt("Tree", -48, 24) }
			expectAllowed("Tree", -44, 24, 0, placed, FOREST_ONLY, "справа")
			expectAllowed("Tree", -52, 24, 0, placed, FOREST_ONLY, "слева")
			expectAllowed("Tree", -48, 28, 0, placed, FOREST_ONLY, "дальше по z")
			expectAllowed("Tree", -48, 20, 0, placed, FOREST_ONLY, "ближе по z")
			expectAllowed("Bush", -44, 28, 0, placed, FOREST_ONLY, "по диагонали")
		end
	)

	TestKit.test(
		"стоящий объект неизвестного типа места не занимает",
		function()
			local placed = { placedAt("Spaceship", -48, 24) }
			expectAllowed("Tree", -48, 24, 0, placed, FOREST_ONLY)
		end
	)

	TestKit.test("причины отказа есть среди кодов сети", function()
		for _, code in { "UnknownId", "InvalidPosition", "BiomeLocked", "PositionOccupied" } do
			TestKit.equal(Network.ErrorCode[code], code)
		end
	end)
end)
