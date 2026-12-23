local FrameLimiter = {}
FrameLimiter.__index = FrameLimiter

-- Types
export type FrameLimiter = typeof(setmetatable({} :: {
	GetInterval : () -> number,
	LastStepTime : number,
}, FrameLimiter))

-- Skips frames until the interval, in seconds, has passed. It is read again on every frame.
function FrameLimiter.new(getInterval : () -> number) : FrameLimiter
	local self = setmetatable({}, FrameLimiter) :: FrameLimiter

	self.GetInterval = getInterval
	self.LastStepTime = -math.huge

	return self
end

-- Makes the next step wait a full interval from now. A new limiter's first step is due right away.
function FrameLimiter.Restart(self : FrameLimiter)
	self.LastStepTime = os.clock()
end

function FrameLimiter.IsStepDue(self : FrameLimiter) : boolean
	local Interval = self.GetInterval()
	local Now = os.clock()

	if Now - self.LastStepTime < Interval then
		return false
	end

	-- Moves on by whole intervals, so the rate averages out to the limit. After a long gap, it starts over from now.
	if Now - self.LastStepTime >= Interval * 2 then
		self.LastStepTime = Now
	else
		self.LastStepTime += Interval
	end

	return true
end

return FrameLimiter
