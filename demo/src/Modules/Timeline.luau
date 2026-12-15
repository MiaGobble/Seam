local Timeline = {}

-- Services
const RunService = game:GetService("RunService")

-- Variables
local IsPaused = false

function Timeline.Wait(seconds : number)
	local Elapsed = 0

	while Elapsed < seconds do
		local DeltaTime = RunService.Heartbeat:Wait()

		if IsPaused then
			continue
		end

		Elapsed += DeltaTime
	end
end

function Timeline.TogglePause()
	IsPaused = not IsPaused

	return IsPaused
end

return Timeline
