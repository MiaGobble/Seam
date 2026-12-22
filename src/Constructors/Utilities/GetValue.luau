-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local IsState = require(script.Parent.IsState)

return Descriptions.Describe(function(state : any?) : any?
	-- Nothing exists? No problem.
	if state == nil then
		return nil
	end

	-- Is it a state? Return the value of that state.
	if IsState(state) then
		return state:Get()
	end

	-- Just normal userdata? That's cool too.
	return state
end, {Scoping = "Forbidden"})
