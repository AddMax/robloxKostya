--!strict
-- Сеть на клиенте: запросы действий к серверу и приём сообщений о состоянии.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Shared.Network)
local Types = require(ReplicatedStorage.Shared.Types)

-- Сколько секунд ждать появления каналов после входа в игру
local REMOTES_TIMEOUT = 30

local actionFunction: RemoteFunction? = nil
local stateEvent: RemoteEvent? = nil

local Net = {}

local function waitForChannel(folder: Instance, name: string, className: string): Instance?
	local channel = folder:WaitForChild(name, REMOTES_TIMEOUT)
	if not channel or not channel:IsA(className) then
		warn("[Net] channel not found:", name)
		return nil
	end
	return channel
end

-- Находит каналы, созданные сервером. false — за отведённое время они не появились.
function Net.connect(): boolean
	local folder = ReplicatedStorage:WaitForChild(Network.REMOTES_FOLDER_NAME, REMOTES_TIMEOUT)
	if not folder then
		warn("[Net] remotes folder not found")
		return false
	end
	local action = waitForChannel(folder, Network.Channel.Action, "RemoteFunction")
	local state = waitForChannel(folder, Network.Channel.State, "RemoteEvent")
	if not action or not state then
		return false
	end
	actionFunction = action :: RemoteFunction
	stateEvent = state :: RemoteEvent
	return true
end

-- Просит сервер выполнить действие и ждёт ответа. Возвращает true либо false и код отказа
-- из Network.ErrorCode; сбой связи — код Internal.
function Net.request(action: Types.ActionName, payload: { [string]: any }): (boolean, string?)
	local remote = actionFunction
	if not remote then
		return false, Network.ErrorCode.Internal
	end
	local ok, isDone, code = pcall(remote.InvokeServer, remote, action, payload)
	if not ok then
		warn("[Net] request failed:", action, isDone)
		return false, Network.ErrorCode.Internal
	end
	if isDone == true then
		return true, nil
	end
	return false, if type(code) == "string" then code else Network.ErrorCode.Internal
end

-- Подписывает обработчик на сообщения канала State; сообщения, пришедшие раньше подписки,
-- доставляются сразу. nil — каналы не найдены. Подписка живёт всё время работы игры.
function Net.onState(handler: (message: any, first: any, second: any) -> ()): RBXScriptConnection?
	local event = stateEvent
	if not event then
		return nil
	end
	return event.OnClientEvent:Connect(handler)
end

return Net
