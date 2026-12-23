-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(object : Instance, addedTags : {string}) : () -> ()
	for _, tag in addedTags do
		object:AddTag(tag)
	end

	return function()
		for _, tag in addedTags do
			object:RemoveTag(tag)
		end
	end
end, {Scoping = "Forbidden", IsPropertyKey = true})
