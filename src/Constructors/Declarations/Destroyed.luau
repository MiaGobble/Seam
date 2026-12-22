-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(object : Instance, callback : () -> nil)
	object.Destroying:Once(callback)
end, {Scoping = "Forbidden", IsPropertyKey = true})
