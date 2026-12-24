--!strict
-- Сетевые каналы. Создаются один раз при первом обращении и лежат в ReplicatedStorage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Shared.Network)

export type Channels = {
	Action: RemoteFunction,
	State: RemoteEvent,
	Notify: RemoteEvent,
}

local channels: Channels? = nil

local Remotes = {}

-- Каналы сервера. Первый вызов создаёт их; папка появляется у клиентов уже заполненной.
function Remotes.get(): Channels
	if channels then
		return channels
	end

	local folder = Instance.new("Folder")
	folder.Name = Network.REMOTES_FOLDER_NAME

	local action = Instance.new("RemoteFunction")
	action.Name = Network.Channel.Action
	action.Parent = folder

	local state = Instance.new("RemoteEvent")
	state.Name = Network.Channel.State
	state.Parent = folder

	local notify = Instance.new("RemoteEvent")
	notify.Name = Network.Channel.Notify
	notify.Parent = folder

	folder.Parent = ReplicatedStorage

	local created: Channels = { Action = action, State = state, Notify = notify }
	channels = created
	return created
end

return Remotes
