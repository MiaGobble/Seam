local AnimationScheduler = {}

-- Types
type Step = () -> boolean

-- Imports
local Batch = require(script.Parent.Batch)
local Configuration = require(script.Parent.Configuration)
local UpdateSignals = require(script.Parent.UpdateSignals)

-- Variables
local Active : {Step} = {}
local IndexOf : {[Step] : number} = {}
local FrameConnection : RBXScriptConnection? = nil
local LastStepTime = -math.huge

-- Swap-remove, so the step that moves keeps a valid index.
local function RemoveAt(index : number)
	local LastIndex = #Active
	local Removed = Active[index]
	local Last = Active[LastIndex]

	Active[index] = Last
	IndexOf[Last] = index
	Active[LastIndex] = nil
	IndexOf[Removed] = nil
end

-- Skips frames to keep to MaxAnimationFPS. Springs and tweens are timed by the clock, so they keep their speed.
local function IsStepDue() : boolean
	local Interval = 1 / Configuration.Get("MaxAnimationFPS")
	local Now = os.clock()

	if Now - LastStepTime < Interval then
		return false
	end

	-- Moves on by whole intervals, so the rate averages out to the limit. After a long gap, it starts over from now.
	if Now - LastStepTime >= Interval * 2 then
		LastStepTime = Now
	else
		LastStepTime += Interval
	end

	return true
end

local function OnFrame()
	if not IsStepDue() then
		return
	end

	Batch.Begin()

	-- Backwards, so a swap-remove only ever moves a step that already ran this frame.
	for index = #Active, 1, -1 do
		local CurrentStep = Active[index]

		if CurrentStep == nil then
			continue
		end

		local IsSuccess, Result = pcall(CurrentStep)

		if not IsSuccess then
			task.spawn(error, Result, 0)
		end

		if (not IsSuccess or Result == true) and IndexOf[CurrentStep] ~= nil then
			RemoveAt(IndexOf[CurrentStep])
		end
	end

	Batch.End()

	if #Active == 0 and FrameConnection ~= nil then
		FrameConnection:Disconnect()
		FrameConnection = nil
	end
end

function AnimationScheduler.Add(step : Step)
	if IndexOf[step] ~= nil then
		return
	end

	table.insert(Active, step)
	IndexOf[step] = #Active

	if FrameConnection == nil then
		FrameConnection = UpdateSignals.OnFramePreUpdate:Connect(OnFrame)
	end
end

function AnimationScheduler.Remove(step : Step)
	local Index = IndexOf[step]

	if Index ~= nil then
		RemoveAt(Index)
	end
end

function AnimationScheduler.IsActive(step : Step) : boolean
	return IndexOf[step] ~= nil
end

return AnimationScheduler
