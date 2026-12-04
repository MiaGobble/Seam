-- Types
type EventBinding = {
	Destroy : (self : EventBinding) -> (),
	Bind : (self : EventBinding, object : Instance, callback : (...any?) -> nil) -> RBXScriptConnection,
}

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Symbol = require(Modules.Symbol)

local ONEVENT_INDEX_SYMBOL = Symbol.new("OnEvent")

return function(eventName : string) : RBXScriptConnection
	local EventBinding = {} :: EventBinding
	local ActiveConnections = setmetatable({}, {__mode = "k",})

	EventBinding.__SEAM_INDEX = ONEVENT_INDEX_SYMBOL
	EventBinding.__SEAM_CAN_BE_SCOPED = false

	function EventBinding.Destroy(self : EventBinding)
		for object, connection in ActiveConnections do
			if connection.Connected then
				connection:Disconnect()
			end

			ActiveConnections[object] = nil
		end
	end

	function EventBinding.Bind(self : EventBinding, object : Instance, callback : (...any?) -> nil)
		local ExistingConnection = ActiveConnections[object]
		if ExistingConnection and ExistingConnection.Connected then
			ExistingConnection:Disconnect()
		end

		local Connection = (object[eventName] :: RBXScriptSignal):Connect(callback)
		ActiveConnections[object] = Connection

		return Connection
	end

	return EventBinding
end
