-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local IsValueChanged = require(Modules.IsValueChanged)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Symbol = require(Modules.Symbol)
local UpdateSignals = require(Modules.UpdateSignals)

-- Constants
const RENDERED_SYMBOL = Symbol.new("RenderedInstance")

return function(callback : (number) -> any?)
	-- The callback runs every frame. Listeners wake only when the value changes.
	local BucketInstance = Bucket.new()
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

	local function Get() : any
		if not IsInitialized then
			CurrentValue = WrappedCallback()
			IsInitialized = true
		end

		return CurrentValue
	end

	local function Destroy()
		BucketInstance:Destroy()
	end

	ActiveComputation = {
		__SEAM_STATE = true,
		__SEAM_OBJECT = RENDERED_SYMBOL,
		__SEAM_BUCKET = BucketInstance,
		Get = Get,
		Bind = StateManager.Bind,
		Destroy = Destroy,
	}

	return ActiveComputation
end
