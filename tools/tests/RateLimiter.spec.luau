-- Тесты лимита частоты запросов. Модуль серверный, но не обращается к движку.

local RateLimiter = require("../../src/server/Lib/RateLimiter")
local TestKit = require("./TestKit")

local NAN = 0 / 0
local RATE = { count = 3, perSeconds = 1 }

TestKit.group("RateLimiter.tryConsume", function()
	TestKit.test(
		"в пределах лимита запросы проходят, сверх — нет",
		function()
			local limiter = RateLimiter.new()
			for attempt = 1, 3 do
				TestKit.isTrue(
					RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10),
					`запрос {attempt}`
				)
			end
			TestKit.isFalse(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10))
			TestKit.isFalse(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10.99))
		end
	)

	TestKit.test(
		"по истечении окна лимит восстанавливается",
		function()
			local limiter = RateLimiter.new()
			for _ = 1, 3 do
				RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10)
			end
			TestKit.isFalse(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10.5))
			TestKit.isTrue(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 11))
		end
	)

	TestKit.test(
		"отброшенные запросы окно не продлевают",
		function()
			local limiter = RateLimiter.new()
			for _ = 1, 3 do
				RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10)
			end
			for step = 1, 9 do
				RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10 + step / 10)
			end
			TestKit.isTrue(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 11))
		end
	)

	TestKit.test(
		"у каждого действия и каждого игрока свой счётчик",
		function()
			local limiter = RateLimiter.new()
			for _ = 1, 3 do
				RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10)
			end
			TestKit.isFalse(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10))
			TestKit.isTrue(RateLimiter.tryConsume(limiter, "1", "RemoveObject", RATE, 10))
			TestKit.isTrue(RateLimiter.tryConsume(limiter, "2", "PlaceObject", RATE, 10))
		end
	)

	TestKit.test("время NaN — запрос отбрасывается", function()
		local limiter = RateLimiter.new()
		TestKit.isFalse(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, NAN))
		TestKit.isTrue(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10))
	end)

	TestKit.test(
		"часы пошли назад — окно начинается заново",
		function()
			local limiter = RateLimiter.new()
			for _ = 1, 3 do
				RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 100)
			end
			TestKit.isTrue(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 5))
		end
	)
end)

TestKit.group("RateLimiter.clear", function()
	TestKit.test(
		"счётчики игрока удаляются, чужие остаются",
		function()
			local limiter = RateLimiter.new()
			for _ = 1, 3 do
				RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10)
				RateLimiter.tryConsume(limiter, "2", "PlaceObject", RATE, 10)
			end
			RateLimiter.clear(limiter, "1")
			TestKit.equal(limiter.windows["1"], nil)
			TestKit.isTrue(RateLimiter.tryConsume(limiter, "1", "PlaceObject", RATE, 10))
			TestKit.isFalse(RateLimiter.tryConsume(limiter, "2", "PlaceObject", RATE, 10))
		end
	)
end)
