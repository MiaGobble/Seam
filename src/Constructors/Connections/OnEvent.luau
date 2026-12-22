-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local CreateBinding = require(Modules.CreateBinding)
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(eventName : string)
	return CreateBinding("OnEvent", function(bucket, object : Instance, callback : (...any) -> ()) : RBXScriptConnection
		return bucket:Add((object :: any)[eventName]:Connect(callback))
	end)
end, {Scoping = "Allowed"})
