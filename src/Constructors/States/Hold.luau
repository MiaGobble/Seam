-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local AnimationScheduler = require(Modules.AnimationScheduler)
local CreateOutputState = require(Modules.CreateOutputState)
local Descriptions = require(Modules.Descriptions)
local Follow = require(Modules.Follow)
local FrameLimiter = require(Modules.FrameLimiter)
local GetValue = require(Constructors.Utilities.GetValue)
local Types = require(Modules.Types)

return Descriptions.Describe(function(target : any, interval : any) : Types.BaseState<any>
	local ActiveHold, BucketInstance, Publish = CreateOutputState("Hold", GetValue(target))
	local Limiter = FrameLimiter.new(function()
		return GetValue(interval)
	end)

	-- Sleeps again once the latest value is out
	local function Step() : boolean
		if not Limiter:IsStepDue() then
			return false
		end

		Publish(GetValue(target))

		return true
	end

	Limiter:Restart()

	Follow(target, BucketInstance, function()
		AnimationScheduler.Add(Step)
	end)

	BucketInstance:Add(function()
		AnimationScheduler.Remove(Step)
	end)

	return ActiveHold
end, {Scoping = "Allowed"})
