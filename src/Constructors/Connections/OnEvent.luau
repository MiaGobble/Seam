-- Types
type EventBinding = {
	Destroy : (self : EventBinding) -> (),
	Bind : (self : EventBinding, object : Instance, callback : (...any?) -> nil) -> RBXScriptConnection,
}

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(eventName : string) : EventBinding
	local EventBinding = {} :: EventBinding
	local ActiveConnections = setmetatable({}, {__mode = "k"})

	EventBinding.__SEAM_INDEX = "OnEvent"

	function EventBinding.Destroy(_ : EventBinding)
		for object, connection in ActiveConnections do
			if connection.Connected then
				connection:Disconnect()
			end

			ActiveConnections[object] = nil
		end
	end

	function EventBinding.Bind(_ : EventBinding, object : Instance, callback : (...any?) -> nil)
		local ExistingConnection = ActiveConnections[object]

		if ExistingConnection and ExistingConnection.Connected then
			ExistingConnection:Disconnect()
		end

		local Connection = (object[eventName] :: RBXScriptSignal):Connect(callback)
		ActiveConnections[object] = Connection

		return Connection
	end

	return EventBinding
end, {Scoping = "Allowed"})
