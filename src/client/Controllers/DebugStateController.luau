--!strict
-- Временная проверка фазы 2: в Studio печатает состояние в Output при каждом изменении.
-- Интерфейса ещё нет, и иначе увидеть, что пришло от сервера, нечем.
-- Удалить в фазе 5, когда появится HUD.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local State = require(script.Parent.Parent.State)

local DebugStateController = {}

function DebugStateController.Init() end

function DebugStateController.Start()
	if not RunService:IsStudio() then
		return
	end
	State.observe("", function(state: any)
		if state == nil then
			return
		end
		local ok, encoded = pcall(HttpService.JSONEncode, HttpService, state)
		print(
			"[State]",
			if ok then encoded else "не удалось показать состояние"
		)
	end)
end

return DebugStateController
