-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Computed = require(script.Parent.Computed)
local Types = require(Modules.Types)

return Descriptions.Describe(function(source : any) : Types.ComputedInstance<boolean>
	return Computed(function(use : (any) -> any)
		return not use(source)
	end)
end, {Scoping = "Allowed"})
