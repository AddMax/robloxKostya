--!strict
-- Изменение валют и ресурсов игрока. Единственный модуль, которому это разрешено.
-- Каждая функция проверяет и меняет данные без уступки потока и сообщает клиенту новое значение.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Configs.Economy)
local EconomyMath = require(ReplicatedStorage.Shared.Formulas.EconomyMath)
local Types = require(ReplicatedStorage.Shared.Types)
local safeClamp = require(ReplicatedStorage.Shared.Util.safeClamp)
local DataService = require(script.Parent.DataService)
local StateService = require(script.Parent.StateService)

type Currency = "Coins" | "Gems"

local CURRENCY_MAX: { [Currency]: number } = {
	Coins = Economy.MAX_COINS,
	Gems = Economy.MAX_GEMS,
}

local EconomyService = {}

local function getCurrency(data: Types.PlayerData, currency: Currency): number
	return if currency == "Coins" then data.Coins else data.Gems
end

-- Записывает новое значение валюты в пределах лимита и сообщает его клиенту.
local function setCurrency(
	player: Player,
	data: Types.PlayerData,
	currency: Currency,
	value: number
)
	local clamped = safeClamp(value, 0, CURRENCY_MAX[currency])
	if currency == "Coins" then
		data.Coins = clamped
	else
		data.Gems = clamped
	end
	StateService.patch(player, currency, clamped)
end

local function addCurrency(player: Player, currency: Currency, amount: number): boolean
	local data = DataService.getData(player)
	if not data or not EconomyMath.isValidAmount(amount) then
		return false
	end
	setCurrency(player, data, currency, getCurrency(data, currency) + amount)
	return true
end

local function trySpendCurrency(player: Player, currency: Currency, amount: number): boolean
	local data = DataService.getData(player)
	if not data or not EconomyMath.isValidAmount(amount) then
		return false
	end
	-- Сравнение с NaN ложно, поэтому условие записано через «хватает ли»
	local owned = getCurrency(data, currency)
	if not (owned >= amount) then
		return false
	end
	setCurrency(player, data, currency, owned - amount)
	return true
end

function EconomyService.Init() end

function EconomyService.Start() end

-- Начисляет Coins, не выше лимита. false — профиль не загружен или сумма недопустима
-- (допустима целая конечная неотрицательная).
function EconomyService.addCoins(player: Player, amount: number): boolean
	return addCurrency(player, "Coins", amount)
end

-- Списывает Coins, если их хватает. false — без изменений.
function EconomyService.trySpendCoins(player: Player, amount: number): boolean
	return trySpendCurrency(player, "Coins", amount)
end

-- Начисляет Gems, не выше лимита. false — профиль не загружен или сумма недопустима.
function EconomyService.addGems(player: Player, amount: number): boolean
	return addCurrency(player, "Gems", amount)
end

-- Списывает Gems, если их хватает. false — без изменений.
function EconomyService.trySpendGems(player: Player, amount: number): boolean
	return trySpendCurrency(player, "Gems", amount)
end

-- true, если ресурсов игрока хватает на цену. false — также если профиль не загружен.
function EconomyService.canAfford(player: Player, cost: Types.ResourceMap): boolean
	local data = DataService.getData(player)
	return data ~= nil and EconomyMath.canAfford(data.Resources, cost)
end

-- Начисляет ресурсы, каждый не выше лимита. false — профиль не загружен
-- или в наборе неизвестный ресурс либо недопустимая сумма; тогда не начисляется ничего.
function EconomyService.addResources(player: Player, gain: Types.ResourceMap): boolean
	local data = DataService.getData(player)
	if not data or not EconomyMath.isValidCost(gain) then
		return false
	end
	for resource, amount in gain do
		local total = data.Resources[resource] + amount
		data.Resources[resource] = safeClamp(total, 0, Economy.MAX_RESOURCE)
		StateService.patch(player, `Resources.{resource}`, data.Resources[resource])
	end
	return true
end

-- Списывает ресурсы, если хватает каждого. false — без изменений.
function EconomyService.trySpendResources(player: Player, cost: Types.ResourceMap): boolean
	local data = DataService.getData(player)
	if not data or not EconomyMath.canAfford(data.Resources, cost) then
		return false
	end
	for resource, amount in cost do
		local rest = data.Resources[resource] - amount
		data.Resources[resource] = safeClamp(rest, 0, Economy.MAX_RESOURCE)
		StateService.patch(player, `Resources.{resource}`, data.Resources[resource])
	end
	return true
end

return EconomyService
