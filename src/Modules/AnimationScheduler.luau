local AnimationScheduler = {}

-- Types
type Step = () -> boolean

-- Imports
local Batch = require(script.Parent.Batch)
local Configuration = require(script.Parent.Configuration)
local FrameLimiter = require(script.Parent.FrameLimiter)
local Graph = require(script.Parent.Graph)
local UpdateSignals = require(script.Parent.UpdateSignals)

-- Variables
local ActiveSteps : {Step} = {}
local StepIndexes : {[Step] : number} = {}
local FrameConnection : any = nil -- An RBXScriptConnection, or the connection a custom signal returns
local ConnectedSignal : any = nil
local Limiter : FrameLimiter.FrameLimiter

local function GetFrameInterval() : number
	return 1 / Configuration.Get("MaxAnimationFPS")
end

-- Springs and tweens are timed by the clock, so skipped frames keep their speed
Limiter = FrameLimiter.new(GetFrameInterval)

-- Swap-remove, so the step that moves keeps a valid index.
local function RemoveAt(index : number)
	local LastIndex = #ActiveSteps
	local RemovedStep = ActiveSteps[index]
	local LastStep = ActiveSteps[LastIndex]

	ActiveSteps[index] = LastStep
	StepIndexes[LastStep] = index
	ActiveSteps[LastIndex] = nil
	StepIndexes[RemovedStep] = nil
end

local function OnFrame()
	if not Limiter:IsStepDue() then
		return
	end

	Batch.Begin()

	-- Backwards, so a swap-remove only ever moves a step that already ran this frame.
	for index = #ActiveSteps, 1, -1 do
		local CurrentStep = ActiveSteps[index]

		if CurrentStep == nil then
			continue
		end

		local IsSuccess, Result = pcall(CurrentStep)

		if not IsSuccess then
			task.spawn(error, Result, 0)
		end

		if (not IsSuccess or Result == true) and StepIndexes[CurrentStep] ~= nil then
			RemoveAt(StepIndexes[CurrentStep])
		end
	end

	Batch.End()

	-- The frame already grouped its updates, so they are not deferred past it
	if not Batch.IsOpen() then
		Graph.Flush()
	end

	if #ActiveSteps == 0 and FrameConnection ~= nil then
		FrameConnection:Disconnect()
		FrameConnection = nil
	end
end

function AnimationScheduler.Add(step : Step)
	if StepIndexes[step] ~= nil then
		return
	end

	table.insert(ActiveSteps, step)
	StepIndexes[step] = #ActiveSteps

	if FrameConnection == nil then
		ConnectedSignal = UpdateSignals.GetAnimationSignal()
		FrameConnection = ConnectedSignal:Connect(OnFrame)
	end
end

-- Moves running animations onto the current AnimationSignal, right away
function AnimationScheduler.RefreshSignal()
	local Signal = UpdateSignals.GetAnimationSignal()

	if FrameConnection == nil or Signal == ConnectedSignal then
		return
	end

	FrameConnection:Disconnect()
	ConnectedSignal = Signal
	FrameConnection = Signal:Connect(OnFrame)
end

function AnimationScheduler.Remove(step : Step)
	local Index = StepIndexes[step]

	if Index ~= nil then
		RemoveAt(Index)
	end
end

function AnimationScheduler.IsActive(step : Step) : boolean
	return StepIndexes[step] ~= nil
end

return AnimationScheduler
