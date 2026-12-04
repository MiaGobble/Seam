-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Batch = require(Modules.Batch)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local Symbol = require(Modules.Symbol)

return function(callback : () -> any)
	local BucketInstance = Bucket.new()
	local ChangedSignal = Signal.new()
	local AttachedSignal = Signal.new()
	local CurrentValue = nil
	local CurrentStatus : string = "Idle"
	local CurrentError = nil
	local RequestId = 0
	local ActiveResource : any

	local function EmitChanged()
		Batch.Fire(ChangedSignal, "Value", CurrentValue)
	end

	local function Refresh()
		RequestId += 1
		local ThisRequestId = RequestId

		CurrentStatus = "Loading"
		CurrentError = nil
		EmitChanged()

		task.spawn(function()
			local Success, Result = pcall(callback)

			if ThisRequestId ~= RequestId then
				return
			end

			if Success then
				CurrentValue = Result
				CurrentStatus = "Ready"
				CurrentError = nil
			else
				CurrentStatus = "Error"
				CurrentError = Result
			end

			EmitChanged()
		end)
	end

	local ResourceObject = {
		__SEAM_OBJECT = Symbol.new("Resource"),
		Changed = ChangedSignal,
		AttachedToInstance = AttachedSignal,
		Refresh = Refresh,
	}

	function ResourceObject.Destroy()
		BucketInstance:Destroy()
		BucketInstance = nil
	end

	ActiveResource = setmetatable({}, {
		__index = function(_, index)
			if index == "Value" then
				return CurrentValue
			elseif index == "Status" then
				return CurrentStatus
			elseif index == "Error" then
				return CurrentError
			end

			return ResourceObject[index]
		end,
		__newindex = function(_, index, newValue)
			if index == "Value" then
				CurrentValue = newValue
				CurrentStatus = "Ready"
				CurrentError = nil
				EmitChanged()
				return
			elseif index == "Status" then
				CurrentStatus = newValue
				EmitChanged()
				return
			elseif index == "Error" then
				CurrentError = newValue
				EmitChanged()
				return
			end

			error("Ran into an unexpected error")
		end,
		__call = function(self, object : Instance, index : string)
			AttachedSignal:Fire(object)

			BucketInstance:Add(StateManager.AttachStateToObject(object, {
				Value = function()
					return self.Value
				end,

				Changed = ChangedSignal,

				PropertyName = index,
			}))

			return ActiveResource
		end,
	})

	Refresh()

	return ActiveResource
end
