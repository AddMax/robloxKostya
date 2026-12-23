--!strict
-- Проверка места для объекта на участке: сетка, границы биомов, пересечения.
-- Чистые функции. Сервер использует их для решения, клиент — для предпросмотра.

local Types = require("../Types")
local Biomes = require("../Configs/Biomes")
local Objects = require("../Configs/Objects")
local PlotConfig = require("../Configs/Plot")

-- Причины отказа совпадают с кодами из Network.ErrorCode
export type PlacementError = "UnknownId" | "InvalidPosition" | "BiomeLocked" | "PositionOccupied"

local QUARTER_TURNS = 4

local PlacementMath = {}

local function isOnGrid(coordinate: number): boolean
	-- NaN и бесконечность дают NaN в остатке и проверку не проходят
	return coordinate % PlotConfig.GRID_SIZE == 0
end

local function isValidRotation(rot: number): boolean
	return rot == math.floor(rot) and rot >= 0 and rot < QUARTER_TURNS
end

-- Проверяет клетки области: nil — все лежат в открытых биомах.
local function checkCells(
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	openBiomes: Types.OpenBiomes
): PlacementError?
	local step = PlotConfig.GRID_SIZE
	local hasLockedCell = false
	for cellX = x, x + sizeX - step, step do
		for cellZ = z, z + sizeZ - step, step do
			local biome = PlacementMath.biomeAt(cellX + step / 2, cellZ + step / 2)
			if not biome then
				return "InvalidPosition"
			end
			if not openBiomes[biome] then
				hasLockedCell = true
			end
		end
	end
	return if hasLockedCell then "BiomeLocked" else nil
end

local function overlapsAny(
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	placed: { Types.SavedObject }
): boolean
	for _, other in placed do
		local otherSizeX, otherSizeZ = PlacementMath.footprint(other.type, other.rot)
		if otherSizeX and otherSizeZ then
			local overlapsX = x < other.x + otherSizeX and other.x < x + sizeX
			local overlapsZ = z < other.z + otherSizeZ and other.z < z + sizeZ
			if overlapsX and overlapsZ then
				return true
			end
		end
	end
	return false
end

-- Размер области объекта в studs по осям X и Z с учётом поворота.
-- nil, nil — объект неизвестен или поворот недопустим.
function PlacementMath.footprint(objectId: string, rot: number): (number?, number?)
	local config = Objects[objectId]
	if not config or not isValidRotation(rot) then
		return nil, nil
	end
	local sizeX = config.size.x * PlotConfig.GRID_SIZE
	local sizeZ = config.size.z * PlotConfig.GRID_SIZE
	if rot % 2 == 1 then
		return sizeZ, sizeX
	end
	return sizeX, sizeZ
end

-- Биом, которому принадлежит точка участка. nil — точка вне участка.
function PlacementMath.biomeAt(x: number, z: number): Types.BiomeId?
	for id, config in Biomes do
		local bounds = config.bounds
		local isInsideX = x >= bounds.minX and x < bounds.maxX
		local isInsideZ = z >= bounds.minZ and z < bounds.maxZ
		if isInsideX and isInsideZ then
			return id
		end
	end
	return nil
end

-- Можно ли поставить объект углом в точку (x, z). placed — уже стоящие объекты.
-- При отказе возвращает false и причину: неизвестный объект, позиция вне сетки или участка,
-- закрытый биом (самого объекта или любой клетки под ним), пересечение с другим объектом.
function PlacementMath.canPlace(
	objectId: string,
	x: number,
	z: number,
	rot: number,
	placed: { Types.SavedObject },
	openBiomes: Types.OpenBiomes
): (boolean, PlacementError?)
	local config = Objects[objectId]
	if not config then
		return false, "UnknownId"
	end
	local sizeX, sizeZ = PlacementMath.footprint(objectId, rot)
	if not sizeX or not sizeZ or not isOnGrid(x) or not isOnGrid(z) then
		return false, "InvalidPosition"
	end
	if not openBiomes[config.biome] then
		return false, "BiomeLocked"
	end

	local cellError = checkCells(x, z, sizeX, sizeZ, openBiomes)
	if cellError then
		return false, cellError
	end
	if overlapsAny(x, z, sizeX, sizeZ, placed) then
		return false, "PositionOccupied"
	end
	return true, nil
end

return PlacementMath
