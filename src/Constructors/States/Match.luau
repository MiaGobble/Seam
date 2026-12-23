-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Computed = require(script.Parent.Computed)
local Types = require(Modules.Types)

return Descriptions.Describe(function(source : any, conditions : any) : Types.MatchInstance<any>
	local ActiveMatch : any = Computed(function(use : (any) -> any)
		local Key = use(source)

		return use(use(conditions)[Key])
	end)

	-- Its own name, because Children destroys what a Computed drops, and the values given to Match are reused
	ActiveMatch.__SEAM_OBJECT = "Match"

	return ActiveMatch
end, {Scoping = "Allowed"})
