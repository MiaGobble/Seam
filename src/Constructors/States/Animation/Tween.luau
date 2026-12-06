-- Services
local TweenService = game:GetService("TweenService")

-- Imports
local Constructors = script.Parent.Parent.Parent
local Modules = Constructors.Parent.Modules
local Graph = require(Modules.Graph)
local GetValue = require(Constructors.Utilities.GetValue)
local StateManager = require(Modules.StateManager)
local ValuePacker = require(Modules.ValuePacker)
local AnimationScheduler = require(Modules.AnimationScheduler)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local IsValueChanged = require(Modules.IsValueChanged)
local Symbol = require(Modules.Symbol)

return function(value : any, tweenInformation : any)
	local CurrentTarget = GetValue(value)
	local ValueType = typeof(CurrentTarget)

	-- Each part of a value is a separate track. For example, a UDim2 is four tracks that share one start time.
	local Positions = ValuePacker.UnpackValue(CurrentTarget, ValueType)
	local Starts = table.clone(Positions)
	local Goals = table.clone(Positions)
	local IsAnimatable = next(Positions) ~= nil
	local StartTime = os.clock()
	local BucketInstance = Bucket.new()
	local AttachedSignal = Signal.new()
	local CurrentValue = CurrentTarget
	local IsDestroyed = false
	local ActiveValue : any
	local Step : () -> boolean

	local function GetAlpha(thisTweenInformation : TweenInfo) : number
		local Duration = thisTweenInformation.Time

		if Duration <= 0 then
			return 1
		end

		return math.clamp((os.clock() - StartTime) / Duration, 0, 1)
	end

	local function Publish(nextValue : any)
		if not IsValueChanged(CurrentValue, nextValue) then
			return
		end

		CurrentValue = nextValue
		Graph.Notify(ActiveValue)
	end

	-- Returns true once every track has reached its goal, which puts the tween to sleep.
	Step = function() : boolean
		if IsDestroyed then
			return true
		end

		local CurrentTweenInformation = GetValue(tweenInformation)
		local Alpha = GetAlpha(CurrentTweenInformation)
		local IsSettled = Alpha >= 1

		if IsSettled then
			for index, goal in Goals do
				Positions[index] = goal
			end
		else
			local UnitPosition = TweenService:GetValue(Alpha, CurrentTweenInformation.EasingStyle, CurrentTweenInformation.EasingDirection)

			for index, start in Starts do
				Positions[index] = start + (Goals[index] - start) * UnitPosition
			end
		end

		Publish(ValuePacker.PackValue(Positions, ValueType))

		return IsSettled
	end

	local function SetTarget(newTarget : any)
		CurrentTarget = GetValue(newTarget)

		if not IsAnimatable then
			Publish(CurrentTarget)
			return
		end

		local NewGoals = ValuePacker.UnpackValue(CurrentTarget, ValueType)
		local IsSameGoal = true

		for index, goal in NewGoals do
			if Goals[index] ~= goal then
				IsSameGoal = false
				break
			end
		end

		-- Already resting at or heading toward this goal, so restarting would only replay the easing.
		if IsSameGoal then
			return
		end

		for index, position in Positions do
			Starts[index] = position
		end

		Goals = NewGoals
		StartTime = os.clock()

		if Step() then
			AnimationScheduler.Remove(Step)
		else
			AnimationScheduler.Add(Step)
		end
	end

	local function SetCurrentValue(newValue : any)
		AnimationScheduler.Remove(Step)

		if not IsAnimatable then
			Publish(newValue)
			return
		end

		local UnpackedValue = ValuePacker.UnpackValue(newValue, ValueType)

		for index, element in UnpackedValue do
			Positions[index] = element
			Starts[index] = element
			Goals[index] = element
		end

		Publish(ValuePacker.PackValue(Positions, ValueType))
	end

	local TweenObject = {
		__SEAM_OBJECT = Symbol.new("Tween"),
		AttachedToInstance = AttachedSignal,
	}

	function TweenObject.Destroy()
		IsDestroyed = true
		AnimationScheduler.Remove(Step)
		BucketInstance:Destroy()
		BucketInstance = nil
	end

	ActiveValue = setmetatable({
		__SEAM_STATE = true,
	}, {
		__call = function(self, object, index)
			AttachedSignal:Fire(object)

			BucketInstance:Add(StateManager.AttachStateToObject(object, {
				Value = function()
					return self.Value
				end,

				Source = self,

				PropertyName = index,
			}))

			return ActiveValue
		end,

		__index = function(_, index)
			if index == "Value" then
				return CurrentValue
			elseif index == "TweenInfo" then
				return tweenInformation
			end

			return TweenObject[index]
		end,

		__newindex = function(_, index, newValue)
			if index == "Target" then
				SetTarget(newValue)
			elseif index == "Value" then
				SetCurrentValue(newValue)
			elseif index == "TweenInfo" then
				tweenInformation = newValue
			end
		end,
	})

	if typeof(value) == "table" and value.__SEAM_OBJECT then
		value(ActiveValue, "Target")
	end

	return ActiveValue
end
