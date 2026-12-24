--!strict
-- Настройки игрока (звук, музыка, советник): обработчик действия SetSetting.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Shared.Network)
local ProfileSchema = require(ReplicatedStorage.Shared.ProfileSchema)
local Types = require(ReplicatedStorage.Shared.Types)
local ActionService = require(script.Parent.ActionService)
local DataService = require(script.Parent.DataService)
local StateService = require(script.Parent.StateService)

local ErrorCode = Network.ErrorCode

local SettingsService = {}

-- Типы полей payload уже проверены ActionService по описанию из Network.
local function onSetSetting(player: Player, payload: { [string]: any }): (boolean, string?)
	local key: string = payload.key
	local value: boolean = payload.value
	if (ProfileSchema.DEFAULT_SETTINGS :: { [string]: boolean })[key] == nil then
		return false, ErrorCode.UnknownId
	end
	local data = DataService.getData(player)
	if not data then
		return false, ErrorCode.NotLoaded
	end

	data.Settings[key :: Types.SettingKey] = value
	StateService.patch(player, `Settings.{key}`, value)
	return true, nil
end

function SettingsService.Init() end

function SettingsService.Start()
	ActionService.register("SetSetting", onSetSetting)
end

return SettingsService
