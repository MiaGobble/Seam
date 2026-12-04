-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Batch = require(Modules.Batch)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local Symbol = require(Modules.Symbol)
local GetValue = require(script.Parent.Parent.Utilities.GetValue)
local IsState = require(script.Parent.Parent.Utilities.IsState)

return function(callback : ((value : any) -> any) -> any?)
	-- This shit has caused me so much pain
	local BucketInstance = Bucket.new()
	local ChangedSignal = Signal.new()
	local DependencyConnections : {[any] : RBXScriptConnection} = {}
	local CurrentValue = nil
	local IsInitialized = false
	local AttachedSignal = Signal.new()
	local IsRecomputing = false
	local RecomputeAndFireChanged
	local ActiveComputation : any

	local function CleanupDependencyConnections()
		for _, connection in DependencyConnections do
			if connection.Connected then
				connection:Disconnect()
			end
		end

		table.clear(DependencyConnections)
	end

	local function RecomputeCore()
		if IsRecomputing then
			return
		end

		IsRecomputing = true

		local SeenDependencies : {[any] : boolean} = {}

		local function Use(thisValue : any)
			-- Is Use connecting to a state? If not, just get the value

			if thisValue ~= nil and IsState(thisValue) then
				SeenDependencies[thisValue] = true

				if DependencyConnections[thisValue] == nil then
					DependencyConnections[thisValue] = thisValue.Changed:Connect(function()
						RecomputeAndFireChanged()
					end)
				end
			end

			return GetValue(thisValue)
		end

		CurrentValue = callback(Use)
		IsInitialized = true

		for dependency, connection in DependencyConnections do
			if not SeenDependencies[dependency] then
				if connection.Connected then
					connection:Disconnect()
				end

				DependencyConnections[dependency] = nil
			end
		end

		IsRecomputing = false
	end

	RecomputeAndFireChanged = function()
		RecomputeCore()
		Batch.Fire(ChangedSignal, "Value", CurrentValue)
	end

	local function RecomputeSilently()
		RecomputeCore()
	end

	local ComputationObject = {
		__SEAM_OBJECT = Symbol.new("ComputedInstance"),
	}

	function ComputationObject.Destroy()
		CleanupDependencyConnections()
		BucketInstance:Destroy()
	end

	ActiveComputation = setmetatable({}, {
		__index = function(_, index)
			if index == "Value" then
				if not IsInitialized then
					RecomputeSilently()
				end

				return CurrentValue
			elseif index == "Changed" then
				if not IsInitialized then
					RecomputeSilently()
				end

				return ChangedSignal
			elseif index == "AttachedToInstance" then
				return AttachedSignal
			end

			return ComputationObject[index]
		end,
		__call = function(_, object : Instance, index : string)
			AttachedSignal:Fire(object)

			BucketInstance:Add(StateManager.AttachStateToObject(object, {
				Value = function()
					if not IsInitialized then
						RecomputeSilently()
					end

					return CurrentValue
				end,

				Changed = ChangedSignal,

				PropertyName = index,
			}))

			return ActiveComputation
		end,
	})

	return ActiveComputation
end
