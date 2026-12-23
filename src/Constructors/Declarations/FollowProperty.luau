-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Bucket = require(Modules.Bucket)
local CreateBinding = require(Modules.CreateBinding)
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(propertyName : string) : CreateBinding.Binding<any, () -> ()>
	return CreateBinding("FollowProperty", function(bucket : Bucket.Bucket, object : Instance, valueState : any) : () -> ()
		bucket:Add(object:GetPropertyChangedSignal(propertyName):Connect(function()
			local PropertyValue = (object :: any)[propertyName]

			if PropertyValue == valueState:Get() then
				return
			end

			valueState:Set(PropertyValue)
		end))

		local StopFollowing = bucket:GetWrappedDestroy()
		bucket:Add(object.Destroying:Once(StopFollowing))

		return StopFollowing
	end)
end, {Scoping = "Forbidden"})
