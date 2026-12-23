--[[
	Each constructor describes itself here, next to its own code. Scope and
	New read the description instead of knowing constructors by name.

	A function without a description is the user's own component, so a scope
	passes itself to it as the first argument.

	This module requires nothing, so any constructor can require it.
]]

local Descriptions = {}

-- Types
export type Description = {
	Scoping : "Allowed" | "Forbidden", -- Allowed: a scope can call it, and cleans up what it returns. Forbidden: a scope refuses it
	CallInScope : ((scope : any, ...any) -> ...any)?, -- For an allowed constructor that needs the scope
	IsSelfTracked : boolean?, -- CallInScope adds what it makes to the scope itself, so the scope leaves the result alone
	IsPropertyKey : boolean?, -- Works as a key in New, like [Seam.Children]
}

-- Variables
local DescriptionByConstructor : {[any] : Description} = setmetatable({}, {__mode = "k"}) :: any

function Descriptions.Describe<T>(constructor : T, description : Description) : T
	DescriptionByConstructor[constructor] = description

	return constructor
end

function Descriptions.Get(constructor : any) : Description?
	return DescriptionByConstructor[constructor]
end

-- Keys made at runtime, such as OnEvent "Activated", carry __SEAM_INDEX instead of a description
function Descriptions.IsPropertyKey(key : any) : boolean
	local KeyDescription = DescriptionByConstructor[key]

	if KeyDescription ~= nil then
		return KeyDescription.IsPropertyKey == true
	end

	return typeof(key) == "table" and key.__SEAM_INDEX ~= nil
end

return Descriptions
