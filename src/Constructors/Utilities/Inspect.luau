-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)
local Types = require(Modules.Types)

return Descriptions.Describe(function(object : any, debugName : string) : Types.Connection
	if not debugName then
		error("Expected DebugName, got nil")
	end

	if typeof(object) ~= "table" or object.__SEAM_STATE ~= true then
		error("Inspect expected a Seam state")
	end

	return Graph.Listen(object, function()
		print(`SEAM_{debugName} = {object:Get()}`)
	end)
end, {Scoping = "Allowed"})
