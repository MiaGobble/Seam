-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

-- Copies target without the listed keys. The original table is left alone.
return Descriptions.Describe(function(target : {[string] : any}, strippedProperties : {string}) : {[string] : any}
	local Stripped = table.clone(target)

	for _, propertyName in strippedProperties do
		Stripped[propertyName] = nil
	end

	return Stripped
end, {Scoping = "Forbidden"})
