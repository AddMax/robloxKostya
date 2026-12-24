-- Запуск всех тестов кода, не зависящего от движка: src/shared и чистые модули сервера. Запуск: ./dev test
-- Завершается с кодом 1, если хотя бы один тест провален.

local process = require("@lune/process")

local TestKit = require("./TestKit")

require("./EcosystemMath.spec")
require("./SpawnMath.spec")
require("./IncomeMath.spec")
require("./PlacementMath.spec")
require("./Configs.spec")
require("./Network.spec")
require("./EconomyMath.spec")
require("./ProfileSchema.spec")
require("./StatePath.spec")
require("./RateLimiter.spec")

if TestKit.report() > 0 then
	process.exit(1)
end
