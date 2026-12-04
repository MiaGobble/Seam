-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Symbol = require(Modules.Symbol)

return function(componentModule : {[any] : any})
	-- This function just validates what we have and turns the module into a class

	if not componentModule.Init then
		error("Component requires an Init() method")
	end

	if not componentModule.Construct then
		error("Component requires a Construct() method")
	end

	componentModule.__index = componentModule

	local ComponentSymbol = Symbol.new("Component")

	return setmetatable({}, {
		__index = function(_, index)
			if index == "__SEAM_COMPONENT" then
				return ComponentSymbol
			end

			return componentModule[index]
		end,
		__newindex = function(_, index, value)
			componentModule[index] = value
		end,
		__call = function(_, thisScope, properties)
			local ClassInstance = setmetatable({}, componentModule)

			ClassInstance:Init(thisScope, properties)

			return ClassInstance:Construct(thisScope, properties)
		end,
	})
end
