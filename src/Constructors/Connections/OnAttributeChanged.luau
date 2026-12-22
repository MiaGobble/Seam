-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local CreateBinding = require(Modules.CreateBinding)
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(attributeName : string)
	return CreateBinding("OnAttributeChanged", function(bucket, object : Instance, callback : (...any) -> ()) : RBXScriptConnection
		return bucket:Add(object:GetAttributeChangedSignal(attributeName):Connect(callback))
	end)
end, {Scoping = "Allowed"})
