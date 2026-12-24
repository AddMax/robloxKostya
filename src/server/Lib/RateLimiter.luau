--!strict
-- Лимит частоты запросов: отдельный счётчик на каждую пару «владелец — действие».
-- Время передаётся снаружи, поэтому модуль не обращается к движку и проверяется тестами.

export type Rate = {
	count: number,
	perSeconds: number,
}

type Window = {
	startedAt: number,
	used: number,
}

export type RateLimiter = {
	windows: { [string]: { [string]: Window } },
}

local RateLimiter = {}

function RateLimiter.new(): RateLimiter
	return { windows = {} }
end

-- Учитывает один запрос. false — лимит rate для этого действия исчерпан, запрос нужно отбросить.
-- Окно отсчитывается от первого запроса и длится rate.perSeconds секунд.
function RateLimiter.tryConsume(
	limiter: RateLimiter,
	owner: string,
	action: string,
	rate: Rate,
	now: number
): boolean
	-- NaN во времени сделал бы все сравнения ложными и окно вечным
	if now ~= now then
		return false
	end

	local ownerWindows = limiter.windows[owner]
	if not ownerWindows then
		ownerWindows = {}
		limiter.windows[owner] = ownerWindows
	end

	local window = ownerWindows[action]
	if not window or now - window.startedAt >= rate.perSeconds or now < window.startedAt then
		window = { startedAt = now, used = 0 }
		ownerWindows[action] = window
	end

	if window.used >= rate.count then
		return false
	end
	window.used += 1
	return true
end

-- Удаляет все счётчики владельца. Вызывается при выходе игрока.
function RateLimiter.clear(limiter: RateLimiter, owner: string)
	limiter.windows[owner] = nil
end

return RateLimiter
