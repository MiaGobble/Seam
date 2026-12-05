-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local IsValueChanged = require(Modules.IsValueChanged)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local Symbol = require(Modules.Symbol)
local UpdateSignals = require(Modules.UpdateSignals)

return function(callback : (number) -> any?)
	-- The callback runs every frame. Listeners wake only when the value changes.
	local BucketInstance = Bucket.new()
	local AttachedSignal = Signal.new()
	local CurrentValue = nil
	local IsInitialized = false
	local LastFrame = os.clock()
	local ActiveComputation : any

	local WrappedCallback = function()
		local DeltaTime = os.clock() - LastFrame
		LastFrame = os.clock()

		return callback(DeltaTime)
	end

	BucketInstance:Add(UpdateSignals.OnFramePreUpdate:Connect(function()
		local Previous = CurrentValue
		local NextValue = WrappedCallback()

		CurrentValue = NextValue
		IsInitialized = true

		if not IsValueChanged(Previous, NextValue) then
			return
		end

		Graph.Notify(ActiveComputation)
	end))

	local RenderedObject = {
		__SEAM_OBJECT = Symbol.new("RenderedInstance"),
		AttachedToInstance = AttachedSignal,
	}

	function RenderedObject.Destroy()
		BucketInstance:Destroy()
	end

	ActiveComputation = setmetatable({
		__SEAM_STATE = true,
	}, {
		__index = function(_, index)
			if index == "Value" then
				if not IsInitialized then
					CurrentValue = WrappedCallback()
					IsInitialized = true
				end

				return CurrentValue
			end

			return RenderedObject[index]
		end,
		__call = function(self, object : Instance, index : string)
			AttachedSignal:Fire(object)

			BucketInstance:Add(StateManager.AttachStateToObject(object, {
				Value = function()
					return self.Value
				end,
				Source = self,
				PropertyName = index,
			}))

			return ActiveComputation
		end,
	})

	return ActiveComputation
end
