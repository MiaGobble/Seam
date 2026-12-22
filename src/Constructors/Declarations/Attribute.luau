-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local CreateBinding = require(Modules.CreateBinding)
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)
local IsState = require(script.Parent.Parent.Utilities.IsState)

return Descriptions.Describe(function(attributeName : string)
	return CreateBinding("Attribute", function(bucket, object : Instance, attributeValue : any) : () -> ()
		local PreviousValue = object:GetAttribute(attributeName)

		if IsState(attributeValue) then
			bucket:Add(Graph.Listen(attributeValue, function()
				object:SetAttribute(attributeName, attributeValue:Get())
			end))

			bucket:Add(object.Destroying:Once(bucket:GetWrappedDestroy()))
			object:SetAttribute(attributeName, attributeValue:Get())
		else
			object:SetAttribute(attributeName, attributeValue)
		end

		return function()
			bucket:Destroy()
			object:SetAttribute(attributeName, PreviousValue)
		end
	end)
end, {Scoping = "Forbidden"})
