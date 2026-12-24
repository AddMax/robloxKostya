--!strict
-- Канал Action: единая точка приёма запросов клиента. Проверяет запрос и передаёт его
-- обработчику, который зарегистрировал сервис-владелец действия.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Shared.Network)
local Types = require(ReplicatedStorage.Shared.Types)
local checkPayload = require(ReplicatedStorage.Shared.Util.checkPayload)
local RateLimiter = require(script.Parent.Parent.Lib.RateLimiter)
local Remotes = require(script.Parent.Parent.Lib.Remotes)
local DataService = require(script.Parent.DataService)

-- Обработчик получает payload, уже проверенный по описанию из Network.
-- Возвращает true либо false и код отказа из Network.ErrorCode.
export type Handler = (player: Player, payload: { [string]: any }) -> (boolean, string?)

local ErrorCode = Network.ErrorCode

local handlers: { [string]: Handler } = {}
local limiter = RateLimiter.new()

local ActionService = {}

local function ownerKey(player: Player): string
	return tostring(player.UserId)
end

-- Порядок проверок задан в docs/ARCHITECTURE.md, раздел 2.5.
local function onInvoke(player: Player, action: any, payload: any): (boolean, string?)
	if type(action) ~= "string" then
		return false, ErrorCode.UnknownAction
	end
	local spec = (Network.Actions :: { [string]: Types.ActionSpec })[action]
	local handler = handlers[action]
	if not spec or not handler then
		return false, ErrorCode.UnknownAction
	end
	if not RateLimiter.tryConsume(limiter, ownerKey(player), action, spec.rate, os.clock()) then
		return false, ErrorCode.RateLimited
	end
	if not checkPayload(spec.fields, payload) then
		return false, ErrorCode.InvalidPayload
	end
	if not DataService.isLoaded(player) then
		return false, ErrorCode.NotLoaded
	end

	local ok, isDone, code = pcall(handler, player, payload)
	if not ok then
		warn("[ActionService] handler failed:", action, player.UserId, isDone)
		return false, ErrorCode.Internal
	end
	if isDone == true then
		return true, nil
	end
	return false, if type(code) == "string" then code else ErrorCode.Internal
end

function ActionService.Init() end

function ActionService.Start()
	Remotes.get().Action.OnServerInvoke = onInvoke
end

-- Назначает обработчик действия. Сервисы вызывают это в своём Start.
-- Действие должно быть описано в Network.Actions; второй обработчик на то же действие — ошибка.
function ActionService.register(action: Types.ActionName, handler: Handler)
	if not Network.Actions[action] then
		error(`[ActionService] действие не описано в Network: {action}`)
	end
	if handlers[action] then
		error(`[ActionService] у действия уже есть обработчик: {action}`)
	end
	handlers[action] = handler
end

function ActionService.PlayerRemoving(player: Player)
	RateLimiter.clear(limiter, ownerKey(player))
end

return ActionService
