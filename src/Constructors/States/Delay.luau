-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local AnimationScheduler = require(Modules.AnimationScheduler)
local CreateOutputState = require(Modules.CreateOutputState)
local Descriptions = require(Modules.Descriptions)
local Follow = require(Modules.Follow)
local GetValue = require(Constructors.Utilities.GetValue)
local Types = require(Modules.Types)

return Descriptions.Describe(function(source : any, delayTime : any) : Types.BaseState<any>
	local ActiveDelay, BucketInstance, Publish = CreateOutputState("Delay", GetValue(source))
	local Changes : {{Value : any, Time : number}} = {} -- Oldest first

	-- Sends every change that is old enough, and sleeps once none are left
	local function Step() : boolean
		local LatestTime = os.clock() - GetValue(delayTime)

		while Changes[1] ~= nil and Changes[1].Time <= LatestTime do
			Publish(table.remove(Changes, 1).Value)
		end

		return Changes[1] == nil
	end

	Follow(source, BucketInstance, function(newValue : any)
		table.insert(Changes, {Value = newValue, Time = os.clock()})
		AnimationScheduler.Add(Step)
	end)

	BucketInstance:Add(function()
		AnimationScheduler.Remove(Step)
	end)

	return ActiveDelay
end, {Scoping = "Allowed"})
