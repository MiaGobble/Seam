-- Services
const DebrisService = game:GetService("Debris")

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(object : Instance, cleanupTime : number)
	DebrisService:AddItem(object, cleanupTime) -- Debris instead of task.delay, because its cleanup never errors
end, {Scoping = "Forbidden", IsPropertyKey = true})
