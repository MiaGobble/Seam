-- Services
const DebrisService = game:GetService("Debris")

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(object : Instance, cleanupTime : number)
	-- This is really simple, but the reason I use Debris service
	-- over a task.delay() is because it guarantees error-free cleanup

	DebrisService:AddItem(object, cleanupTime)
end, {Scoping = "Forbidden", IsPropertyKey = true})
