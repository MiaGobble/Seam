-- Imports
local Constructors = script.Parent.Parent.Parent
local Utilities = Constructors.Utilities
local Modules = Constructors.Parent.Modules
local GetValue = require(Utilities.GetValue)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local ValuePacker = require(Modules.ValuePacker)
local AnimationScheduler = require(Modules.AnimationScheduler)
local Bucket = require(Modules.Bucket)
local IsValueChanged = require(Modules.IsValueChanged)
local Follow = require(Modules.Follow)

-- Constants
const EPSILON = 0.001

local function GetPositionAndVelocity(oldPosition : number, oldVelocity : number, target : number, dampening : any, speed : any, timeStarted : number) : (number, number)
	local Dampening = (dampening :: any) :: number
	local Speed = (speed :: any) :: number
	local TimePassed = os.clock() - timeStarted
	local TimeValue = TimePassed * Speed
	local DampeningSquared = Dampening ^ 2
	local HighSpeedTime = nil
	local Cosine = nil
	local Sine = nil

	if DampeningSquared < 1 then
		-- Under dampened

		HighSpeedTime = (1 - DampeningSquared) ^ 0.5

		local EulersFastTime = math.exp(-Dampening * TimeValue) / HighSpeedTime
		Cosine = EulersFastTime * math.cos(HighSpeedTime * TimeValue)
		Sine = EulersFastTime * math.sin(HighSpeedTime * TimeValue)
	elseif DampeningSquared == 1 then
		-- Critically dampened

		HighSpeedTime = 1

		local EulersFastTime = math.exp(-Dampening * TimeValue)
		Cosine = EulersFastTime
		Sine = EulersFastTime * TimeValue
	else
		-- Over dampened

		HighSpeedTime = (DampeningSquared - 1) ^ 0.5
		Cosine = math.exp((-Dampening + HighSpeedTime) * TimeValue) / (2 * HighSpeedTime) + math.exp((-Dampening - HighSpeedTime) * TimeValue) / (2 * HighSpeedTime)
		Sine = math.exp((-Dampening + HighSpeedTime) * TimeValue) / (2 * HighSpeedTime) - math.exp((-Dampening - HighSpeedTime) * TimeValue) / (2 * HighSpeedTime)
	end

	local PositionWeight = HighSpeedTime * Cosine + Dampening * Sine
	local Position = PositionWeight * oldPosition + (1 - PositionWeight) * target + (Sine / Speed) * oldVelocity
	local Velocity = -Speed * Sine * oldPosition + Speed * Sine * target + (HighSpeedTime * Cosine - Dampening * Sine) * oldVelocity

	return Position, Velocity
end

local function ConvertValueToUnpackedSprings(value : any)
	local ValueType = typeof(value)
	local UnpackedValue = ValuePacker.UnpackValue(value, ValueType)

	for index, element in UnpackedValue do
		UnpackedValue[index] = {
			StartingPosition = element,
			Velocity = 0,
			StartingTime = os.clock(),
			Target = element,
		}
	end

	return UnpackedValue
end

return function(value : any, speed : any, dampening : any)
	local CurrentTarget = GetValue(value)
	local ValueType = typeof(CurrentTarget)
	local UnpackedSprings = ConvertValueToUnpackedSprings(CurrentTarget)
	local IsAnimatable = next(UnpackedSprings) ~= nil
	local PackedValues = {}
	local BucketInstance = Bucket.new()
	local CurrentValue = CurrentTarget
	local LastValue = CurrentTarget
	local IsSleeping = true
	local ActiveValue : any

	-- Returns true once every component has settled, which puts the spring to sleep.
	local function Step() : boolean
		if BucketInstance == nil or UnpackedSprings == nil then
			return true
		end

		local CurrentDampening = GetValue(dampening)
		local CurrentSpeed = GetValue(speed)
		local IsSettled = true

		-- Each part of a value is separated into separate springs. For example, a Vector3 is three separate springs.
		for index, thisSpring in UnpackedSprings do
			-- Do the math to get position and velocity of spring
			local Position, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, CurrentDampening, CurrentSpeed, thisSpring.StartingTime)

			-- Snap to value based on epsilon to prevent forever retargeting
			if math.abs(Position) <= EPSILON then
				Position = 0
			elseif math.abs(Position - thisSpring.Target) <= EPSILON then
				Position = thisSpring.Target
			end

			-- Prevent sleeping if a spring is still moving
			if math.abs(Position - thisSpring.Target) > EPSILON or math.abs(Velocity) > EPSILON then
				IsSettled = false
			end

			PackedValues[index] = Position
		end

		-- Ensure springs stay frozen after settled and ready to sleep
		if IsSettled then
			for index, thisSpring in UnpackedSprings do
				thisSpring.StartingPosition = thisSpring.Target
				thisSpring.Velocity = 0
				thisSpring.StartingTime = os.clock()
				PackedValues[index] = thisSpring.Target
			end

			IsSleeping = true
		end

		CurrentValue = ValuePacker.PackValue(PackedValues, ValueType)

		if IsValueChanged(LastValue, CurrentValue) then
			Graph.Notify(ActiveValue)
		end

		LastValue = CurrentValue

		return IsSettled
	end

	local function Wake()
		if not IsAnimatable or BucketInstance == nil then
			return
		end

		IsSleeping = false
		AnimationScheduler.Add(Step)
	end

	local function Publish(nextValue : any)
		if not IsValueChanged(CurrentValue, nextValue) then
			return
		end

		CurrentValue = nextValue
		LastValue = nextValue
		Graph.Notify(ActiveValue)
	end

	local function Get() : any
		return CurrentValue
	end

	local function Set(_, newValue : any)
		if not IsAnimatable then
			Publish(newValue)
			return
		end

		local UnpackedNewValue = ValuePacker.UnpackValue(newValue, ValueType)

		for index, thisSpring in UnpackedSprings do
			local _, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

			thisSpring.StartingPosition = UnpackedNewValue[index]
			thisSpring.Velocity = Velocity
			thisSpring.StartingTime = os.clock()
		end

		Wake()
	end

	local function SetTarget(_, newTarget : any)
		CurrentTarget = GetValue(newTarget)

		if not IsAnimatable then
			Publish(CurrentTarget)
			return
		end

		local UnpackedNewValue = ValuePacker.UnpackValue(CurrentTarget, ValueType)

		if IsSleeping then
			local IsSameTarget = true

			for index, thisSpring in UnpackedSprings do
				if thisSpring.Target ~= UnpackedNewValue[index] then
					IsSameTarget = false
					break
				end
			end

			-- A resting spring told to stay where it is has nothing to animate.
			if IsSameTarget then
				return
			end
		end

		for index, thisSpring in UnpackedSprings do
			local Position, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

			thisSpring.StartingPosition = Position
			thisSpring.Velocity = Velocity
			thisSpring.StartingTime = os.clock()
			thisSpring.Target = UnpackedNewValue[index]
		end

		Wake()
	end

	local function GetVelocity() : any
		local VelocityValues = {}

		for index, thisSpring in UnpackedSprings do
			local _, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

			VelocityValues[index] = Velocity
		end

		return ValuePacker.PackValue(VelocityValues, ValueType)
	end

	local function SetVelocity(_, newVelocity : any)
		local UnpackedNewValue = ValuePacker.UnpackValue(newVelocity, ValueType)

		for index, thisSpring in UnpackedSprings do
			local Position = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

			thisSpring.Velocity = UnpackedNewValue[index]
			thisSpring.StartingPosition = Position
			thisSpring.StartingTime = os.clock()
		end

		Wake()
	end

	local function GetSpeed() : any
		return speed
	end

	local function SetSpeed(_, newSpeed : any)
		speed = newSpeed

		-- Only a moving spring changes course when its constants change.
		if not IsSleeping then
			Wake()
		end
	end

	local function GetDampening() : any
		return dampening
	end

	local function SetDampening(_, newDampening : any)
		dampening = newDampening

		if not IsSleeping then
			Wake()
		end
	end

	local function Destroy()
		AnimationScheduler.Remove(Step)
		UnpackedSprings = nil
		BucketInstance:Destroy()
		BucketInstance = nil
	end

	ActiveValue = {
		__SEAM_STATE = true,
		__SEAM_OBJECT = "Spring",
		__SEAM_BUCKET = BucketInstance,
		Get = Get,
		Set = Set,
		SetTarget = SetTarget,
		GetVelocity = GetVelocity,
		SetVelocity = SetVelocity,
		GetSpeed = GetSpeed,
		SetSpeed = SetSpeed,
		GetDampening = GetDampening,
		SetDampening = SetDampening,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
	}

	Follow(value, BucketInstance, function(newValue : any)
		SetTarget(nil, newValue)
	end)

	return ActiveValue
end
