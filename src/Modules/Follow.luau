-- Imports
local Modules = script.Parent
local Constructors = Modules.Parent.Constructors
local Bucket = require(Modules.Bucket)
local IsState = require(Constructors.Utilities.IsState)
local Graph = require(Modules.Graph)

return function(source : any, bucket : Bucket.Bucket, callback : (newValue : any) -> ())
	if not IsState(source) then
		return
	end

	bucket:Add(Graph.Listen(source, function()
		callback(source:Get())
	end))
end
