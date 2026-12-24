-- Проверка, что общий код работает в самом Roblox, а не только под Lune:
-- строковые пути require должны находить соседние модули.
-- Как запустить: открыть build/ReverseIsland.rbxl в Studio (или подключиться через Rojo),
-- открыть View → Command Bar, вставить этот файл целиком и нажать Enter.
-- Ожидаемый вывод в окне Output — шесть строк «OK» и строка «Все проверки пройдены».

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:FindFirstChild("Shared")
if not shared then
	error(
		"В ReplicatedStorage нет папки Shared: проект не собран или Rojo не подключён"
	)
end

local failedCount = 0
local function check(label, actual, expected)
	if actual == expected then
		print("OK    " .. label)
	else
		failedCount += 1
		warn(`ОШИБКА  {label}: ожидалось {expected}, получено {actual}`)
	end
end

local SpawnMath = require(shared.Formulas.SpawnMath)
local IncomeMath = require(shared.Formulas.IncomeMath)
local EcosystemMath = require(shared.Formulas.EcosystemMath)
local PlacementMath = require(shared.Formulas.PlacementMath)
local Network = require(shared.Network)
local ProfileSchema = require(shared.ProfileSchema)

check("SpawnMath.spawnChance(80)", SpawnMath.spawnChance(80), 0.4)
check("IncomeMath.objectCost Tree №3", IncomeMath.objectCost("Tree", 2).Seeds, 17)
check("EcosystemMath.compute пустого участка", EcosystemMath.compute({}).Sunlight, 8)
check(
	"PlacementMath.canPlace",
	PlacementMath.canPlace("Tree", -48, 24, 0, {}, { Forest = true }),
	true
)

check(
	"ProfileSchema: профиль нового игрока",
	ProfileSchema.isValid(ProfileSchema.createDefault()),
	true
)

local actionCount = 0
for _ in Network.Actions do
	actionCount += 1
end
check("Network: число действий", actionCount, 15)

if failedCount == 0 then
	print("Все проверки пройдены")
else
	warn(`Не пройдено проверок: {failedCount}`)
end
