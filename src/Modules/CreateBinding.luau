--[[
	Creates a key for New that is made at runtime, such as OnEvent "Activated".

	New calls Bind with the instance and the value given to the key. Each
	bind gets its own bucket, and connect adds whatever has to stop to it.
	What connect returns is what Bind returns.

	Binding the same instance again stops the previous bind. Destroy stops
	the binding on every instance.
]]

-- Types
export type Binding<Value, Result> = {
	Bind : (self : Binding<Value, Result>, object : Instance, value : Value) -> Result,
	Destroy : (self : Binding<Value, Result>) -> (),
}

-- Imports
local Bucket = require(script.Parent.Bucket)

-- Types extended
type Connect<Value, Result> = (bucket : Bucket.Bucket, object : Instance, value : Value) -> Result

return function<Value, Result>(indexName : string, connect : Connect<Value, Result>) : Binding<Value, Result>
	local BucketByObject = setmetatable({}, {__mode = "k"}) :: any
	local Binding = {
		__SEAM_INDEX = indexName,
	}

	function Binding.Bind(_ : any, object : Instance, value : Value) : Result
		local PreviousBucket = BucketByObject[object]

		if PreviousBucket ~= nil then
			PreviousBucket:Destroy()
		end

		local BucketInstance = Bucket.new()
		BucketByObject[object] = BucketInstance

		return connect(BucketInstance, object, value)
	end

	function Binding.Destroy(_ : any)
		for _, bucketInstance in BucketByObject do
			bucketInstance:Destroy()
		end

		table.clear(BucketByObject)
	end

	return Binding :: any
end
