-- Types
type Keyframe = {any} -- {TimeDelta : number, Callback : () -> any}
type Properties = {
	Looped : any?, -- Each can be a state
	LoopDelayTime : any?,
	IsPlaying : any?,
}

-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local AnimationScheduler = require(Modules.AnimationScheduler)
local CreateOutputState = require(Modules.CreateOutputState)
local Descriptions = require(Modules.Descriptions)
local Follow = require(Modules.Follow)
local GetValue = require(Constructors.Utilities.GetValue)
local Types = require(Modules.Types)

local function AssertValidSequence(sequence : {Keyframe})
	for index, keyframe in sequence do
		if typeof(index) ~= "number" then
			error("Sequenced needs an array of keyframes, got a dictionary")
		elseif typeof(keyframe) ~= "table" or typeof(keyframe[1]) ~= "number" then
			error(`Sequenced keyframe {index} needs a time`)
		elseif typeof(keyframe[2]) ~= "function" then
			error(`Sequenced keyframe {index} needs a callback`)
		end
	end
end

return Descriptions.Describe(function(sequence : {Keyframe}, properties : Properties?) : Types.BaseState<any>
	AssertValidSequence(sequence)

	local Settings : Properties = properties or {}
	local ActiveSequenced, BucketInstance, Publish = CreateOutputState("Sequenced", nil)
	local NextIndex = 1
	local TimeWaited = 0 -- Since the last keyframe
	local LastTime = os.clock()
	local HasLooped = false

	local function IsPlaying() : boolean
		return Settings.IsPlaying == nil or GetValue(Settings.IsPlaying) == true
	end

	local function PlayKeyframe(callback : () -> any)
		Publish(callback())
	end

	-- Plays every keyframe that is due, and sleeps once paused or finished
	local function Step() : boolean
		local Now = os.clock()

		if not IsPlaying() then
			return true
		end

		TimeWaited += Now - LastTime
		LastTime = Now

		while sequence[NextIndex] ~= nil do
			local Keyframe = sequence[NextIndex]
			local WaitTime = Keyframe[1]

			if NextIndex == 1 and HasLooped then
				WaitTime += GetValue(Settings.LoopDelayTime) or 0
			end

			if TimeWaited < WaitTime then
				return false
			end

			TimeWaited -= WaitTime
			NextIndex += 1
			task.spawn(PlayKeyframe, Keyframe[2]) -- In its own thread, so it can yield or error without stopping the sequence

			-- The callback can pause or destroy the sequence
			if not IsPlaying() or not AnimationScheduler.IsActive(Step) then
				return true
			end
		end

		if not GetValue(Settings.Looped) or #sequence == 0 then
			TimeWaited = 0

			return true
		end

		-- One loop per frame at most, so a sequence with no waits can't run forever
		NextIndex = 1
		HasLooped = true

		return false
	end

	local function Wake()
		if AnimationScheduler.IsActive(Step) or not IsPlaying() then
			return
		end

		LastTime = os.clock()
		AnimationScheduler.Add(Step)
	end

	Follow(Settings.IsPlaying, BucketInstance, function()
		-- Playing a finished sequence starts it over
		if IsPlaying() and sequence[NextIndex] == nil then
			NextIndex = 1
			TimeWaited = 0
			HasLooped = false
		end

		Wake()
	end)

	Follow(Settings.Looped, BucketInstance, Wake)

	BucketInstance:Add(function()
		AnimationScheduler.Remove(Step)
	end)

	Wake()

	-- Keyframes with no wait play right away, so the state can start with a value
	if AnimationScheduler.IsActive(Step) and Step() then
		AnimationScheduler.Remove(Step)
	end

	return ActiveSequenced
end, {Scoping = "Allowed"})
