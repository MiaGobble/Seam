-- Types
type EventBinding = {
	Destroy : (self : EventBinding) -> (),
	Bind : (self : EventBinding, object : Instance, callback : (...any?) -> nil) -> (),
}

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Symbol = require(Modules.Symbol)

return function(attributeName : string)
	local EventBinding = {} :: EventBinding
	local ActiveConnections = setmetatable({}, {__mode = "k",})

	EventBinding.__SEAM_INDEX = Symbol.new("OnAttributeChanged")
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

		local Connection = object:GetAttributeChangedSignal(attributeName):Connect(callback)
		ActiveConnections[object] = Connection
	end

	return EventBinding
end
