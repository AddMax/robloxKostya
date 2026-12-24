--!strict
-- Участки: поиск островов на карте, выдача свободного участка при входе,
-- перевод координат между участком и миром.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotConfig = require(ReplicatedStorage.Shared.Configs.Plot)
local Types = require(ReplicatedStorage.Shared.Types)
local KickMessage = require(script.Parent.Parent.Lib.KickMessage)
local StateService = require(script.Parent.StateService)

type Plot = {
	id: number,
	origin: BasePart,
	spawn: SpawnLocation?,
	objects: Folder,
	creatures: Folder,
	owner: Player?,
}

-- Высота над точкой появления, на которую переносится уже появившийся персонаж
local SPAWN_HEIGHT_OFFSET = 4

local plots: { [number]: Plot } = {}
local plotByPlayer: { [Player]: Plot } = {}

local PlotService = {}

local function publicPath(plot: Plot): string
	return `Plots.{plot.id}`
end

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

-- Собирает запись участка из экземпляра карты. nil — это не участок или у него нет якоря.
local function readPlot(instance: Instance): Plot?
	local id = tonumber(instance.Name)
	if not id or id < 1 or id > PlotConfig.PLOT_COUNT or math.floor(id) ~= id then
		return nil
	end
	local origin = instance:FindFirstChild(PlotConfig.ORIGIN_NAME)
	if not origin or not origin:IsA("BasePart") then
		warn("[PlotService] plot has no origin part:", instance:GetFullName())
		return nil
	end
	local spawn = instance:FindFirstChild(PlotConfig.SPAWN_NAME)
	return {
		id = id,
		origin = origin,
		spawn = if spawn and spawn:IsA("SpawnLocation") then spawn else nil,
		objects = ensureFolder(instance, PlotConfig.OBJECTS_FOLDER_NAME),
		creatures = ensureFolder(instance, PlotConfig.CREATURES_FOLDER_NAME),
		owner = nil,
	}
end

local function findFreePlot(): Plot?
	for id = 1, PlotConfig.PLOT_COUNT do
		local plot = plots[id]
		if plot and not plot.owner then
			return plot
		end
	end
	return nil
end

-- Ставит игрока на его участок: будущие появления — через точку участка,
-- уже появившийся персонаж переносится сразу.
local function moveToPlot(player: Player, plot: Plot)
	local spawn = plot.spawn
	if not spawn then
		return
	end
	player.RespawnLocation = spawn
	local character = player.Character
	if character then
		character:PivotTo(spawn.CFrame * CFrame.new(0, SPAWN_HEIGHT_OFFSET, 0))
	end
end

function PlotService.Init() end

function PlotService.Start()
	local folder = Workspace:FindFirstChild(PlotConfig.PLOTS_FOLDER_NAME)
	if not folder then
		warn(
			"[PlotService] no plots on the map: run tools/studio/build_plots.luau in Studio Command Bar"
		)
		return
	end
	for _, child in folder:GetChildren() do
		local plot = readPlot(child)
		if plot then
			plots[plot.id] = plot
		end
	end
end

-- Выдаёт игроку свободный участок. false — свободных нет, игрок отключён.
function PlotService.PlayerAdded(player: Player): boolean
	local plot = findFreePlot()
	if not plot then
		warn("[PlotService] no free plot for player:", player.UserId)
		player:Kick(KickMessage.ServerFull)
		return false
	end

	plot.owner = player
	plotByPlayer[player] = plot
	local publicInfo: Types.PlotPublicState = { ownerUserId = player.UserId }
	StateService.setPublic(publicPath(plot), publicInfo)
	moveToPlot(player, plot)
	return true
end

-- Освобождает участок игрока. Для игрока без участка ничего не делает.
function PlotService.PlayerRemoving(player: Player)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plot.owner = nil
	plotByPlayer[player] = nil
	StateService.setPublic(publicPath(plot), nil)
end

-- Номер участка игрока. nil — участок не выдан.
function PlotService.getPlotId(player: Player): number?
	local plot = plotByPlayer[player]
	return if plot then plot.id else nil
end

-- Владелец участка. nil — участок свободен или такого номера нет.
function PlotService.getOwner(plotId: number): Player?
	local plot = plots[plotId]
	return if plot then plot.owner else nil
end

-- Точка мира на уровне земли участка для координат участка (x, z). nil — участка нет.
function PlotService.toWorld(plotId: number, x: number, z: number): Vector3?
	local plot = plots[plotId]
	if not plot then
		return nil
	end
	local position: Vector3 = plot.origin.CFrame:PointToWorldSpace(Vector3.new(x, 0, z))
	return position
end

-- Координаты участка (x, z) для точки мира. nil, nil — участка нет.
function PlotService.toPlot(plotId: number, position: Vector3): (number?, number?)
	local plot = plots[plotId]
	if not plot then
		return nil, nil
	end
	local localPosition: Vector3 = plot.origin.CFrame:PointToObjectSpace(position)
	return localPosition.X, localPosition.Z
end

-- Положение и поворот начала координат участка. nil — участка нет.
function PlotService.getOriginCFrame(plotId: number): CFrame?
	local plot = plots[plotId]
	return if plot then plot.origin.CFrame else nil
end

-- Папка построек участка. nil — участка нет.
function PlotService.getObjectsFolder(plotId: number): Folder?
	local plot = plots[plotId]
	return if plot then plot.objects else nil
end

-- Папка существ участка. nil — участка нет.
function PlotService.getCreaturesFolder(plotId: number): Folder?
	local plot = plots[plotId]
	return if plot then plot.creatures else nil
end

return PlotService
