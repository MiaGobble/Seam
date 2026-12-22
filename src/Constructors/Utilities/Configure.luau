-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local AnimationScheduler = require(Modules.AnimationScheduler)
local Configuration = require(Modules.Configuration)

-- Merges the given keys into Seam's internal settings. Keys left out keep their current value.
return Descriptions.Describe(function(configuration : {[string] : any})
	Configuration.Set(configuration)
	AnimationScheduler.RefreshSignal()
end, {Scoping = "Forbidden"})
