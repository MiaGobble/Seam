-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local AnimationScheduler = require(Modules.AnimationScheduler)
local CreateOutputState = require(Modules.CreateOutputState)
local Descriptions = require(Modules.Descriptions)
local FrameLimiter = require(Modules.FrameLimiter)
local GetValue = require(Constructors.Utilities.GetValue)
local Types = require(Modules.Types)

local function GetRandomNumber(min : any, max : any) : number
	local Min = GetValue(min)

	return Min + (GetValue(max) - Min) * math.random()
end

return Descriptions.Describe(function(min : any, max : any, updateInterval : any) : Types.BaseState<number>
	local ActiveRandomizer, BucketInstance, Publish = CreateOutputState("Randomizer", GetRandomNumber(min, max))
	local Limiter = FrameLimiter.new(function()
		return GetValue(updateInterval)
	end)

	-- Never sleeps, because it always has a next number
	local function Step() : boolean
		if Limiter:IsStepDue() then
			Publish(GetRandomNumber(min, max))
		end

		return false
	end

	Limiter:Restart()
	AnimationScheduler.Add(Step)

	BucketInstance:Add(function()
		AnimationScheduler.Remove(Step)
	end)

	return ActiveRandomizer
end, {Scoping = "Allowed"})
