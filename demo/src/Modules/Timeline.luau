local Timeline = {}

-- Constants
const PACE = 0.65 -- Scales every pause between beats. Lower moves the tour along faster

-- Services
const RunService = game:GetService("RunService")

-- Variables
local IsPaused = false

-- Counts only the time that passes while the tour is not paused
local function WaitUnpaused(seconds : number)
	local Elapsed = 0

	while Elapsed < seconds do
		local DeltaTime = RunService.Heartbeat:Wait()

		if IsPaused then
			continue
		end

		Elapsed += DeltaTime
	end
end

-- A pause between beats, shortened by PACE
function Timeline.Wait(seconds : number)
	WaitUnpaused(seconds * PACE)
end

-- Waits out an animation, which PACE does not speed up
function Timeline.WaitExact(seconds : number)
	WaitUnpaused(seconds)
end

function Timeline.TogglePause()
	IsPaused = not IsPaused

	return IsPaused
end

return Timeline
