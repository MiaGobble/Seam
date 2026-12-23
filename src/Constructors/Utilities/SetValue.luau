-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(state : any?, newValue : any?) : any?
	if typeof(state) == "table" and typeof(state.Set) == "function" then
		state:Set(newValue)
	end

	return newValue
end, {Scoping = "Forbidden"})
