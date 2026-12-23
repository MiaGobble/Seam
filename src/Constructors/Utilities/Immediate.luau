-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)
local IsState = require(script.Parent.IsState)

-- Changes to this state go out right away, even with DeferUpdates on. Returns the same state.
return Descriptions.Describe(function<T>(state : T) : T
	if not IsState(state) then
		error(`Immediate expected a Seam state, got {typeof(state)}`)
	end

	Graph.SetImmediate(state)

	return state
end, {Scoping = "Forbidden"})
