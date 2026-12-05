-- Services
local DebrisService = game:GetService("Debris")

return function(object : Instance, cleanupTime : number)
	-- This is really simple, but the reason I use Debris service
	-- over a task.delay() is because it guarantees error-free cleanup

	DebrisService:AddItem(object, cleanupTime)
end
