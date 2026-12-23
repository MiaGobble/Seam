-- Imports
local Modules = script.Parent
local Bucket = require(Modules.Bucket)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)

-- A read-only state that changes when its constructor calls publish. Destroying the state destroys its bucket.
return function(objectName : string, initialValue : any) : (any, Bucket.Bucket, (newValue : any) -> ())
	local BucketInstance = Bucket.new()
	local CurrentValue = initialValue
	local ActiveState : any

	local function Get() : any
		return CurrentValue
	end

	local function Destroy()
		BucketInstance:Destroy()
	end

	local function Publish(newValue : any)
		if CurrentValue == newValue then
			return
		end

		CurrentValue = newValue
		Graph.Notify(ActiveState)
	end

	ActiveState = {
		__SEAM_STATE = true,
		__SEAM_OBJECT = objectName,
		__SEAM_BUCKET = BucketInstance,
		Get = Get,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
	}

	return ActiveState, BucketInstance, Publish
end
