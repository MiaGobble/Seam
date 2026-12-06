--[[
	One frame connection drives every moving Spring and Tween.

	Each animated state used to hold its own PreRender connection, so fifty
	moving states meant fifty engine-to-Luau calls and fifty graph flushes a
	frame. Here the steps run back to back inside one batch, so the frame
	flushes the graph once. A step returns true once it has settled, which
	removes it until the state wakes it again. The connection only exists
	while something is moving.
]]

local AnimationScheduler = {}

-- Types
type Step = () -> boolean

-- Imports
local Batch = require(script.Parent.Batch)
local UpdateSignals = require(script.Parent.UpdateSignals)

-- Variables
local Active : {Step} = {}
local IndexOf : {[Step] : number} = {}
local FrameConnection : RBXScriptConnection? = nil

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

local function OnFrame()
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
