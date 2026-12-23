-- Запуск всех тестов общего кода из src/shared. Запуск: ./dev test
-- Завершается с кодом 1, если хотя бы один тест провален.

local process = require("@lune/process")

local TestKit = require("./TestKit")

require("./EcosystemMath.spec")
require("./SpawnMath.spec")
require("./IncomeMath.spec")
require("./PlacementMath.spec")
require("./Configs.spec")
require("./Network.spec")

if TestKit.report() > 0 then
	process.exit(1)
end
