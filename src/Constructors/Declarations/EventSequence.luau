-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Bucket = require(Modules.Bucket)
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)
local UpdateSignals = require(Modules.UpdateSignals)

-- Variables
local HasWarned = false

return Descriptions.Describe(function(sequenceKeyframes : {{any}}) : any
	if not HasWarned then
		HasWarned = true
		warn(`Seam.EventSequence is deprecated. Use Seam.Sequenced instead\n{CreateDeepTraceback()}`)
	end

	local CurrentTime = 0
	local PlayedIndexes = {}
	local EventSequenceInstance = {}
	local PlayingBucket = nil
	local IsPaused = false

	for index, keyframe in sequenceKeyframes do
		if typeof(index) ~= "number" then
			error("Attempted to pass dictionary for sequence keyframes")
		end

		if typeof(keyframe[1]) ~= "number" then
			error("EventSequenceKeypoint needs a time")
		end

		if typeof(keyframe[2]) ~= "function" then
			error("EventSequenceKeypoint needs callback")
		end
	end

	EventSequenceInstance.Looped = false
	EventSequenceInstance.LoopDelayTime = 0

	function EventSequenceInstance.Play()
		if PlayingBucket then
			EventSequenceInstance.Stop()
		end

		IsPaused = false
		PlayingBucket = Bucket.new()

		PlayingBucket:Add(UpdateSignals.OnFrameUpdate:Connect(function(deltaTime : number)
			if IsPaused then
				return
			end

			CurrentTime += deltaTime

			for index, keyframe in sequenceKeyframes do
				if PlayedIndexes[index] then
					continue
				end

				local PreviousTotalTime = 0

				for previousIndex = 1, index - 1 do
					PreviousTotalTime += sequenceKeyframes[previousIndex][1]
				end

				if CurrentTime >= keyframe[1] + PreviousTotalTime then
					PlayedIndexes[index] = true
					task.spawn(keyframe[2])
				end
			end

			if #sequenceKeyframes ~= #PlayedIndexes then
				return
			end

			if EventSequenceInstance.Looped then
				CurrentTime = -EventSequenceInstance.LoopDelayTime
				table.clear(PlayedIndexes)
			else
				PlayingBucket:Destroy()
			end
		end))

		PlayingBucket:Add(function()
			CurrentTime = 0
			PlayingBucket = nil
			IsPaused = false
			PlayedIndexes = {}
		end)
	end

	function EventSequenceInstance.Stop()
		if not PlayingBucket then
			return
		end

		PlayingBucket:Destroy()
	end

	function EventSequenceInstance.Pause()
		if not PlayingBucket then
			return
		end

		IsPaused = true
	end

	function EventSequenceInstance.Resume()
		if not PlayingBucket then
			return
		end

		IsPaused = false
	end

	-- Lets a scope or Bucket clean the sequence up
	EventSequenceInstance.Destroy = EventSequenceInstance.Stop

	return EventSequenceInstance
end, {Scoping = "Allowed"})
