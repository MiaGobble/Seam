-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)

return Descriptions.Describe(function(object : any, callback : (propertyChanged : string, newValue : any) -> nil) : any
	if typeof(object) == "Instance" then
		return object.Changed:Connect(function(propertyName : string)
			callback(propertyName, object[propertyName])
		end)
	end

	if typeof(object) ~= "table" or object.__SEAM_STATE ~= true then
		error("OnChanged expected an Instance or a Seam state")
	end

	return Graph.Listen(object, function()
		callback("Value", object:Get())
	end)
end, {Scoping = "Allowed", IsPropertyKey = true})
