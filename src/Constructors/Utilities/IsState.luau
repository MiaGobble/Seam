-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)

return Descriptions.Describe(function(checkedValue : any?) : boolean
	return typeof(checkedValue) == "table" and checkedValue.__SEAM_STATE == true
end, {Scoping = "Forbidden"})
