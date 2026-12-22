-- Types
type EventBinding = {
	Destroy : (self : EventBinding) -> (),
	Bind : (self : EventBinding, object : Instance, valueState : any) -> (() -> ())?,
}

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(propertyName : string) : EventBinding
	local EventBinding = {} :: EventBinding
	local ActiveConnections = setmetatable({}, {__mode = "k"})

	local function CleanupObjectConnection(object : Instance)
		local ConnectionBucket = ActiveConnections[object]

		if ConnectionBucket == nil then
			return
		end

		if ConnectionBucket.PropertyConnection ~= nil and ConnectionBucket.PropertyConnection.Connected then
			ConnectionBucket.PropertyConnection:Disconnect()
		end

		if ConnectionBucket.DestroyingConnection ~= nil and ConnectionBucket.DestroyingConnection.Connected then
			ConnectionBucket.DestroyingConnection:Disconnect()
		end

		ActiveConnections[object] = nil
	end

	EventBinding.__SEAM_INDEX = "FollowProperty"

	function EventBinding.Destroy(_ : EventBinding)
		for object in ActiveConnections do
			CleanupObjectConnection(object)
		end
	end

	function EventBinding.Bind(_ : EventBinding, object : Instance, valueState : any)
		-- Literally just a simple connection and value update
		CleanupObjectConnection(object)

		local PropertyConnection = object:GetPropertyChangedSignal(propertyName):Connect(function()
			local PropertyValue = object[propertyName]

			if PropertyValue == valueState:Get() then
				return
			end

			valueState:Set(PropertyValue)
		end)

		local DestroyingConnection = object.Destroying:Connect(function()
			CleanupObjectConnection(object)
		end)

		ActiveConnections[object] = {
			PropertyConnection = PropertyConnection,
			DestroyingConnection = DestroyingConnection,
		}

		return function()
			CleanupObjectConnection(object)
		end
	end

	return EventBinding
end, {Scoping = "Forbidden"})
