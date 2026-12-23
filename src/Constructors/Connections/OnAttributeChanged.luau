-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Bucket = require(Modules.Bucket)
local CreateBinding = require(Modules.CreateBinding)
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(attributeName : string) : CreateBinding.Binding<(...any) -> (), RBXScriptConnection>
	return CreateBinding("OnAttributeChanged", function(bucket : Bucket.Bucket, object : Instance, callback : (...any) -> ()) : RBXScriptConnection
		return bucket:Add(object:GetAttributeChangedSignal(attributeName):Connect(callback))
	end)
end, {Scoping = "Allowed"})
