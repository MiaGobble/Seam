-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Signal = require(Modules.Signal)

return function(object : any, callback : (attachedInstance : Instance) -> nil)
	local AttachedSignal = object.AttachedToInstance

	-- Created on first use, so a state nobody watches does not carry a signal.
	if AttachedSignal == nil then
		AttachedSignal = Signal.new()
		object.AttachedToInstance = AttachedSignal
	end

	return AttachedSignal:Connect(callback)
end
