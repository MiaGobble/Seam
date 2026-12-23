-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Bucket = require(Modules.Bucket)
local CreateBinding = require(Modules.CreateBinding)
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(attributeName : string) : CreateBinding.Binding<any, () -> ()>
	return CreateBinding("FollowAttribute", function(bucket : Bucket.Bucket, object : Instance, valueState : any) : () -> ()
		bucket:Add(object:GetAttributeChangedSignal(attributeName):Connect(function()
			local AttributeValue = object:GetAttribute(attributeName)

			if AttributeValue == valueState:Get() then
				return
			end

			valueState:Set(AttributeValue)
		end))

		local StopFollowing = bucket:GetWrappedDestroy()
		bucket:Add(object.Destroying:Once(StopFollowing))

		return StopFollowing
	end)
end, {Scoping = "Forbidden"})
