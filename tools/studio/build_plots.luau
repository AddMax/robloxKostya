-- Строит на карте шесть островов-заглушек под участки игроков: Workspace/Plots/1…6.
-- Размеры зон берутся из Configs/Biomes, имена частей — из Configs/Plot.
-- Заглушки нужны до фазы 8; потом на их место встают настоящие острова с теми же именами частей.
--
-- Как запустить: открыть место в Studio с подключённым Rojo (или собранный build/ReverseIsland.rbxl),
-- открыть View → Command Bar, вставить этот файл целиком и нажать Enter. Затем сохранить место.
-- Повторный запуск перестраивает острова, созданные этим скриптом; папку Plots,
-- собранную вручную, он не трогает и останавливается с ошибкой.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:FindFirstChild("Shared")
if not shared then
	error(
		"В ReplicatedStorage нет папки Shared: проект не собран или Rojo не подключён"
	)
end

local Biomes = require(shared.Configs.Biomes)
local PlotConfig = require(shared.Configs.Plot)

-- Атрибут папки Plots, по которому скрипт узнаёт свою работу
local GENERATED_ATTRIBUTE = "RI_Generated"

local COLUMNS = 3
-- Расстояние между краями соседних островов
local GAP = 48
-- Запас суши вокруг строительной области
local MARGIN = 8
local GROUND_Y = 10
local ISLAND_THICKNESS = 6
local ZONE_THICKNESS = 0.2
local BARRIER_HEIGHT = 14
local BARRIER_TRANSPARENCY = 0.75
local SPAWN_SIZE = Vector3.new(6, 1, 6)

local ISLAND_COLOR = Color3.fromRGB(196, 178, 128)
local ZONE_COLORS = {
	Forest = Color3.fromRGB(86, 140, 74),
	Pond = Color3.fromRGB(84, 150, 176),
	Meadow = Color3.fromRGB(160, 196, 92),
	Cave = Color3.fromRGB(120, 116, 112),
	Beach = Color3.fromRGB(226, 208, 150),
	NightForest = Color3.fromRGB(52, 78, 92),
}

-- Границы всей строительной области участка
local plotMinX, plotMaxX, plotMinZ, plotMaxZ = math.huge, -math.huge, math.huge, -math.huge
for _, config in Biomes do
	plotMinX = math.min(plotMinX, config.bounds.minX)
	plotMaxX = math.max(plotMaxX, config.bounds.maxX)
	plotMinZ = math.min(plotMinZ, config.bounds.minZ)
	plotMaxZ = math.max(plotMaxZ, config.bounds.maxZ)
end
local islandSizeX = plotMaxX - plotMinX + MARGIN * 2
local islandSizeZ = plotMaxZ - plotMinZ + MARGIN * 2

local function newPart(name, size, cframe, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function makeDecorative(part)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

local function boundsCenter(bounds)
	return (bounds.minX + bounds.maxX) / 2, (bounds.minZ + bounds.maxZ) / 2
end

local function buildZone(plot, origin, biomeId, config)
	local bounds = config.bounds
	local centerX, centerZ = boundsCenter(bounds)
	local sizeX, sizeZ = bounds.maxX - bounds.minX, bounds.maxZ - bounds.minZ

	-- Плитка зоны утоплена в остров: её верх совпадает с уровнем земли
	local zone = newPart(
		"RI_Zone_" .. biomeId,
		Vector3.new(sizeX, ZONE_THICKNESS, sizeZ),
		origin * CFrame.new(centerX, -ZONE_THICKNESS / 2 + 0.01, centerZ),
		ZONE_COLORS[biomeId] or ISLAND_COLOR
	)
	makeDecorative(zone)
	zone.Parent = plot

	if config.price > 0 then
		local barrier = newPart(
			PlotConfig.BARRIER_NAME_PREFIX .. biomeId,
			Vector3.new(sizeX, BARRIER_HEIGHT, sizeZ),
			origin * CFrame.new(centerX, BARRIER_HEIGHT / 2, centerZ),
			ZONE_COLORS[biomeId] or ISLAND_COLOR
		)
		barrier.Transparency = BARRIER_TRANSPARENCY
		barrier.CanTouch = false
		barrier.Parent = plot
	end
end

local function buildSpawn(plot, origin)
	for _, config in Biomes do
		if config.order == 1 then
			local centerX, centerZ = boundsCenter(config.bounds)
			local spawn = Instance.new("SpawnLocation")
			spawn.Name = PlotConfig.SPAWN_NAME
			spawn.Size = SPAWN_SIZE
			spawn.CFrame = origin * CFrame.new(centerX, SPAWN_SIZE.Y / 2, centerZ)
			spawn.Anchored = true
			spawn.Neutral = true
			spawn.Duration = 0
			spawn.Transparency = 1
			spawn.CanCollide = false
			spawn.CanTouch = false
			spawn.CanQuery = false
			spawn.Parent = plot
		end
	end
end

local function buildPlot(id, origin)
	local plot = Instance.new("Model")
	plot.Name = tostring(id)

	local island = newPart(
		"RI_Island",
		Vector3.new(islandSizeX, ISLAND_THICKNESS, islandSizeZ),
		origin
			* CFrame.new(
				(plotMinX + plotMaxX) / 2,
				-ISLAND_THICKNESS / 2,
				(plotMinZ + plotMaxZ) / 2
			),
		ISLAND_COLOR
	)
	island.Parent = plot

	local originPart = newPart(PlotConfig.ORIGIN_NAME, Vector3.new(1, 1, 1), origin, ISLAND_COLOR)
	originPart.Transparency = 1
	makeDecorative(originPart)
	originPart.Parent = plot
	plot.PrimaryPart = originPart

	for biomeId, config in Biomes do
		buildZone(plot, origin, biomeId, config)
	end
	buildSpawn(plot, origin)

	for _, folderName in { PlotConfig.OBJECTS_FOLDER_NAME, PlotConfig.CREATURES_FOLDER_NAME } do
		local folder = Instance.new("Folder")
		folder.Name = folderName
		folder.Parent = plot
	end
	return plot
end

local existing = Workspace:FindFirstChild(PlotConfig.PLOTS_FOLDER_NAME)
if existing then
	if existing:GetAttribute(GENERATED_ATTRIBUTE) ~= true then
		error(
			"В Workspace уже есть папка Plots, созданная не этим скриптом. "
				.. "Переименуйте или удалите её вручную и запустите скрипт снова."
		)
	end
	existing:Destroy()
end

local plots = Instance.new("Folder")
plots.Name = PlotConfig.PLOTS_FOLDER_NAME
plots:SetAttribute(GENERATED_ATTRIBUTE, true)

for id = 1, PlotConfig.PLOT_COUNT do
	local column = (id - 1) % COLUMNS
	local row = math.floor((id - 1) / COLUMNS)
	local origin = CFrame.new(column * (islandSizeX + GAP), GROUND_Y, row * (islandSizeZ + GAP))
	buildPlot(id, origin).Parent = plots
end

plots.Parent = Workspace
ChangeHistoryService:SetWaypoint("Reverse Island: острова-заглушки")
print(
	`Построено островов: {PlotConfig.PLOT_COUNT}. Сохраните место.`
)
