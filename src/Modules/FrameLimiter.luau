local FrameLimiter = {}
FrameLimiter.__index = FrameLimiter

-- Types
export type FrameLimiter = typeof(setmetatable({} :: {
	SettingName : string,
	LastStepTime : number,
}, FrameLimiter))

-- Imports
local Configuration = require(script.Parent.Configuration)

-- Skips frames to keep to the frame rate in the named setting
function FrameLimiter.new(settingName : string) : FrameLimiter
	return setmetatable({
		SettingName = settingName,
		LastStepTime = -math.huge,
	}, FrameLimiter)
end

function FrameLimiter.IsStepDue(self : FrameLimiter) : boolean
	local Interval = 1 / Configuration.Get(self.SettingName)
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
