-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Bucket = require(Modules.Bucket)
local CreateBinding = require(Modules.CreateBinding)
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(eventName : string) : CreateBinding.Binding<(...any) -> (), RBXScriptConnection>
	return CreateBinding("OnEvent", function(bucket : Bucket.Bucket, object : Instance, callback : (...any) -> ()) : RBXScriptConnection
		return bucket:Add((object :: any)[eventName]:Connect(callback))
	end)
end, {Scoping = "Allowed"})
