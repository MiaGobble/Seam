-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local IsState = require(script.Parent.IsState)

return Descriptions.Describe(function(state : any?) : any?
	if state == nil then
		return nil
	end

	if IsState(state) then
		return state:Get()
	end

	return state
end, {Scoping = "Forbidden"})
