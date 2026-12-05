-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)

return function(object : any, debugName : string)
	if not debugName then
		error("Expected DebugName, got nil")
	end

	if typeof(object) ~= "table" or object.__SEAM_STATE ~= true then
		error("Inspect expected a Seam state")
	end

	return Graph.Listen(object, function()
		print(`SEAM_{debugName}.Value = {object.Value}`)
	end)
end
