-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Computed = require(script.Parent.Computed)
local Types = require(Modules.Types)

return Descriptions.Describe(function(... : any) : Types.ComputedInstance<boolean>
	local Sources = table.pack(...) -- Keeps the count, because a source can be nil

	return Computed(function(use : (any) -> any)
		-- Stops at the first falsy source, so the ones after it are not followed until they matter
		for index = 1, Sources.n do
			if not use(Sources[index]) then
				return false
			end
		end

		return true
	end)
end, {Scoping = "Allowed"})
