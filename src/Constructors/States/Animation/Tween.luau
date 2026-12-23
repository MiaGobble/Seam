-- Services
const TweenService = game:GetService("TweenService")

-- Imports
local Constructors = script.Parent.Parent.Parent
local Utilities = Constructors.Utilities
local Modules = Constructors.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local GetValue = require(Utilities.GetValue)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Types = require(Modules.Types)
local ValuePacker = require(Modules.ValuePacker)
local AnimationScheduler = require(Modules.AnimationScheduler)
local Bucket = require(Modules.Bucket)
local Follow = require(Modules.Follow)

return Descriptions.Describe(function(value : any, tweenInformation : any) : Types.TweenInstance<any>
	local CurrentTarget = GetValue(value)
	local ValueType = typeof(CurrentTarget)

	-- Each part of a value is a separate track. For example, a UDim2 is four tracks that share one start time.
	local Positions = ValuePacker.UnpackValue(CurrentTarget, ValueType)
	local Starts = table.clone(Positions)
	local Goals = table.clone(Positions)
	local IsAnimatable = next(Positions) ~= nil
	local StartTime = os.clock()
	local BucketInstance = Bucket.new()
	local CurrentValue = CurrentTarget
	local IsDestroyed = false
	local TimeScale = 1
	local ActiveValue : any

	local function GetAlpha(thisTweenInformation : TweenInfo) : number
		local Duration = thisTweenInformation.Time * TimeScale

		if Duration <= 0 then
			return 1
		end

		return math.clamp((os.clock() - StartTime) / Duration, 0, 1)
	end

	local function Publish(nextValue : any)
		if CurrentValue == nextValue then
			return
		end

		CurrentValue = nextValue
		Graph.Notify(ActiveValue)
	end

	-- Returns true once every track has reached its goal, which puts the tween to sleep.
	local function Step() : boolean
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

	local function SetTarget(_, newTarget : any)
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

	local function Set(_, newValue : any)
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

	local function Get() : any
		return CurrentValue
	end

	local function GetTweenInfo() : any
		return tweenInformation
	end

	local function SetTweenInfo(_, newTweenInformation : any)
		tweenInformation = newTweenInformation
	end

	local function RandomizeTime(self, change : number) : any
		TimeScale = 1 + change * (math.random() * 2 - 1)

		return self
	end

	local function Destroy()
		IsDestroyed = true
		AnimationScheduler.Remove(Step)
		BucketInstance:Destroy()
		BucketInstance = nil
	end

	ActiveValue = {
		__SEAM_STATE = true,
		__SEAM_OBJECT = "Tween",
		__SEAM_BUCKET = BucketInstance,
		Get = Get,
		Set = Set,
		SetTarget = SetTarget,
		GetTweenInfo = GetTweenInfo,
		SetTweenInfo = SetTweenInfo,
		RandomizeTime = RandomizeTime,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
	}

	Follow(value, BucketInstance, function(newValue : any)
		SetTarget(nil, newValue)
	end)

	return ActiveValue
end, {Scoping = "Allowed"})
