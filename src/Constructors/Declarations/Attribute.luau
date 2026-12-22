-- Types
type EventBinding = {
	Destroy : (self : EventBinding) -> (),
	Bind : (self : EventBinding, object : Instance, attributeValue : any) -> (() -> ())?,
}

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)

return Descriptions.Describe(function(attributeName : string) : EventBinding
	local EventBinding = {} :: EventBinding
	local ActiveConnections = setmetatable({}, {__mode = "k"})

	local function CleanupObjectConnection(object : Instance)
		local ConnectionBucket = ActiveConnections[object]

		if ConnectionBucket == nil then
			return
		end

		if ConnectionBucket.StateConnection ~= nil and ConnectionBucket.StateConnection.Connected then
			ConnectionBucket.StateConnection:Disconnect()
		end

		if ConnectionBucket.DestroyingConnection ~= nil and ConnectionBucket.DestroyingConnection.Connected then
			ConnectionBucket.DestroyingConnection:Disconnect()
		end

		ActiveConnections[object] = nil
	end

	EventBinding.__SEAM_INDEX = "Attribute"

	function EventBinding.Destroy(_ : EventBinding)
		for object in ActiveConnections do
			CleanupObjectConnection(object)
		end
	end

	function EventBinding.Bind(_ : EventBinding, object : Instance, attributeValue : any)
		local PreviousValue = object:GetAttribute(attributeName)

		CleanupObjectConnection(object)

		if typeof(attributeValue) == "table" and attributeValue.__SEAM_STATE == true then
			local StateConnection = Graph.Listen(attributeValue, function()
				object:SetAttribute(attributeName, attributeValue:Get())
			end)

			local DestroyingConnection = object.Destroying:Connect(function()
				CleanupObjectConnection(object)
			end)

			ActiveConnections[object] = {
				StateConnection = StateConnection,
				DestroyingConnection = DestroyingConnection,
			}

			object:SetAttribute(attributeName, attributeValue:Get())

			return function()
				CleanupObjectConnection(object)
				object:SetAttribute(attributeName, PreviousValue)
			end
		end

		-- If we're not using a state, just set the attribute directly
		object:SetAttribute(attributeName, attributeValue)

		return function()
			object:SetAttribute(attributeName, PreviousValue)
		end
	end

	return EventBinding
end, {Scoping = "Forbidden"})
