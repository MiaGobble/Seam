-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Configuration = require(Modules.Configuration)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Types = require(Modules.Types)
local Bucket = require(Modules.Bucket)
local UpdateSignals = require(Modules.UpdateSignals)
local FrameLimiter = require(Modules.FrameLimiter)

local function GetFrameInterval() : number
	return 1 / Configuration.Get("MaxRenderedFPS")
end

return Descriptions.Describe(function(callback : (number) -> any?) : Types.RenderedInstance<any>
	-- The callback runs every frame. Listeners wake only when the value changes.
	local BucketInstance = Bucket.new()
	local CurrentValue = nil
	local IsInitialized = false
	local LastFrame = os.clock()
	local Limiter = FrameLimiter.new(GetFrameInterval)
	local ActiveComputation : any

	local function WrappedCallback()
		local DeltaTime = os.clock() - LastFrame
		LastFrame = os.clock()

		return callback(DeltaTime)
	end

	BucketInstance:Add(UpdateSignals.OnFramePreUpdate:Connect(function()
		-- The callback's delta time covers every skipped frame, so it stays accurate
		if not Limiter:IsStepDue() then
			return
		end

		local Previous = CurrentValue
		local NextValue = WrappedCallback()

		CurrentValue = NextValue
		IsInitialized = true

		if Previous == NextValue then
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
		__SEAM_OBJECT = "RenderedInstance",
		__SEAM_BUCKET = BucketInstance,
		Get = Get,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
	}

	return ActiveComputation
end, {Scoping = "Allowed"})
