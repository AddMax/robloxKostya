--!strict
-- Точка входа клиента: подключает сеть, принимает состояние от сервера, запускает контроллеры.
-- Реестр интерфейса и игровые контроллеры появятся в фазе 5.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(ReplicatedStorage.Shared.Network)
local DebugStateController = require(script.Parent.Controllers.DebugStateController)
local Net = require(script.Parent.Net)
local State = require(script.Parent.State)

type Controller = {
	Init: () -> (),
	Start: () -> (),
}

local CONTROLLERS: { Controller } = {
	DebugStateController,
}

local function onStateMessage(message: any, first: any, second: any)
	if message == Network.StateMessage.Snapshot then
		State.applySnapshot(first)
	elseif message == Network.StateMessage.Patch then
		State.applyPatch(first, second)
	else
		warn("[Main] unknown state message:", message)
	end
end

if Net.connect() then
	for _, controller in CONTROLLERS do
		controller.Init()
	end
	for _, controller in CONTROLLERS do
		controller.Start()
	end
	Net.onState(onStateMessage)
else
	warn("[Main] no connection to the server, the client is not started")
end
