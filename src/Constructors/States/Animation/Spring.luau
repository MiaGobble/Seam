-- Types
type SpringPart = {
	StartingPosition : number,
	Velocity : number,
	Target : number,
}

-- Constants
const EPSILON = 0.001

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

-- Where a spring is after timePassed, as weights that every part of its value shares (see MovePart)
local function GetWeights(dampening : number, speed : number, timePassed : number) : (number, number, number, number)
	-- The motion below divides by speed, so a stopped spring holds where it is.
	if speed == 0 then
		return 1, 0, 0, 1
	end

	local TimeValue = timePassed * speed
	local DampeningSquared = dampening ^ 2
	local HighSpeedTime = nil
	local Cosine = nil
	local Sine = nil

	if DampeningSquared < 1 then
		-- Under dampened

		HighSpeedTime = (1 - DampeningSquared) ^ 0.5

		local EulersFastTime = math.exp(-dampening * TimeValue) / HighSpeedTime
		Cosine = EulersFastTime * math.cos(HighSpeedTime * TimeValue)
		Sine = EulersFastTime * math.sin(HighSpeedTime * TimeValue)
	elseif DampeningSquared == 1 then
		-- Critically dampened

		HighSpeedTime = 1

		local EulersFastTime = math.exp(-dampening * TimeValue)
		Cosine = EulersFastTime
		Sine = EulersFastTime * TimeValue
	else
		-- Over dampened

		HighSpeedTime = (DampeningSquared - 1) ^ 0.5

		local SlowDecay = math.exp((-dampening + HighSpeedTime) * TimeValue) / (2 * HighSpeedTime)
		local FastDecay = math.exp((-dampening - HighSpeedTime) * TimeValue) / (2 * HighSpeedTime)
		Cosine = SlowDecay + FastDecay
		Sine = SlowDecay - FastDecay
	end

	return HighSpeedTime * Cosine + dampening * Sine, Sine / speed, speed * Sine, HighSpeedTime * Cosine - dampening * Sine
end

-- Returns the position and velocity of one part
local function MovePart(part : SpringPart, positionKept : number, positionFromVelocity : number, velocityFromDistance : number, velocityKept : number) : (number, number)
	local Position = positionKept * part.StartingPosition + (1 - positionKept) * part.Target + positionFromVelocity * part.Velocity
	local Velocity = velocityFromDistance * (part.Target - part.StartingPosition) + velocityKept * part.Velocity

	return Position, Velocity
end

-- Each part of a value is its own spring. For example, a Vector3 is three springs that share one start time.
local function CreateParts(value : any) : {SpringPart}
	local Parts = {}

	for index, element in ValuePacker.UnpackValue(value, typeof(value)) do
		Parts[index] = {
			StartingPosition = element,
			Velocity = 0,
			Target = element,
		}
	end

	return Parts
end

return Descriptions.Describe(function(value : any, speed : any, dampening : any) : Types.SpringInstance<any>
	local CurrentTarget = GetValue(value)
	local ValueType = typeof(CurrentTarget)
	local Parts = CreateParts(CurrentTarget)
	local StartTime = os.clock()
	local IsAnimatable = next(Parts) ~= nil
	local PackedValues = {}
	local BucketInstance = Bucket.new()
	local CurrentValue = CurrentTarget
	local IsSleeping = true
	local ActiveSpeed = nil -- The speed and dampening the current motion started with, unset until the spring first moves
	local ActiveDampening = nil
	local SpeedScale = 1
	local DampeningScale = 1
	local ActiveValue : any

	local function GetCurrentWeights() : (number, number, number, number)
		return GetWeights(ActiveDampening, ActiveSpeed, os.clock() - StartTime)
	end

	-- Starts the motion again from where the spring is now, so a change does not rewrite how it got here
	local function RestartMotion()
		local PositionKept, PositionFromVelocity, VelocityFromDistance, VelocityKept = GetCurrentWeights()

		for _, part in Parts do
			part.StartingPosition, part.Velocity = MovePart(part, PositionKept, PositionFromVelocity, VelocityFromDistance, VelocityKept)
		end

		StartTime = os.clock()
	end

	-- Reads speed and dampening, which can be states, and moves on to them without a jump
	local function RefreshConstants()
		local CurrentSpeed = GetValue(speed) * SpeedScale
		local CurrentDampening = GetValue(dampening) * DampeningScale

		if CurrentSpeed == ActiveSpeed and CurrentDampening == ActiveDampening then
			return
		end

		if ActiveSpeed ~= nil then
			RestartMotion()
		end

		ActiveSpeed = CurrentSpeed
		ActiveDampening = CurrentDampening
	end

	local function Publish(nextValue : any)
		if CurrentValue == nextValue then
			return
		end

		CurrentValue = nextValue
		Graph.Notify(ActiveValue)
	end

	-- Returns true once every part has settled, which puts the spring to sleep.
	local function Step() : boolean
		if BucketInstance == nil or Parts == nil then
			return true
		end

		RefreshConstants()

		local PositionKept, PositionFromVelocity, VelocityFromDistance, VelocityKept = GetCurrentWeights()
		local IsSettled = true

		for index, part in Parts do
			local Position, Velocity = MovePart(part, PositionKept, PositionFromVelocity, VelocityFromDistance, VelocityKept)

			-- Snap to value based on epsilon to prevent forever retargeting
			if math.abs(Position) <= EPSILON then
				Position = 0
			elseif math.abs(Position - part.Target) <= EPSILON then
				Position = part.Target
			end

			-- Prevent sleeping if a part is still moving
			if math.abs(Position - part.Target) > EPSILON or math.abs(Velocity) > EPSILON then
				IsSettled = false
			end

			PackedValues[index] = Position
		end

		-- Ensure parts stay frozen after settled and ready to sleep
		if IsSettled then
			for index, part in Parts do
				part.StartingPosition = part.Target
				part.Velocity = 0
				PackedValues[index] = part.Target
			end

			StartTime = os.clock()
			IsSleeping = true
		end

		Publish(ValuePacker.PackValue(PackedValues, ValueType))

		return IsSettled
	end

	local function Wake()
		if not IsAnimatable or BucketInstance == nil then
			return
		end

		IsSleeping = false
		AnimationScheduler.Add(Step)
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

		RefreshConstants()
		RestartMotion()

		for index, part in Parts do
			part.StartingPosition = UnpackedNewValue[index]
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

			for index, part in Parts do
				if part.Target ~= UnpackedNewValue[index] then
					IsSameTarget = false
					break
				end
			end

			-- A resting spring told to stay where it is has nothing to animate.
			if IsSameTarget then
				return
			end
		end

		RefreshConstants()
		RestartMotion()

		for index, part in Parts do
			part.Target = UnpackedNewValue[index]
		end

		Wake()
	end

	local function GetVelocity() : any
		local VelocityValues = {}

		RefreshConstants()

		local PositionKept, PositionFromVelocity, VelocityFromDistance, VelocityKept = GetCurrentWeights()

		for index, part in Parts do
			local _, Velocity = MovePart(part, PositionKept, PositionFromVelocity, VelocityFromDistance, VelocityKept)

			VelocityValues[index] = Velocity
		end

		return ValuePacker.PackValue(VelocityValues, ValueType)
	end

	local function SetVelocity(_, newVelocity : any)
		local UnpackedNewValue = ValuePacker.UnpackValue(newVelocity, ValueType)

		RefreshConstants()
		RestartMotion()

		for index, part in Parts do
			part.Velocity = UnpackedNewValue[index]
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
			RefreshConstants()
		end
	end

	local function GetDampening() : any
		return dampening
	end

	local function SetDampening(_, newDampening : any)
		dampening = newDampening

		if not IsSleeping then
			RefreshConstants()
		end
	end

	local function RandomizeSpeed(self, change : number) : any
		SpeedScale = 1 + change * (math.random() * 2 - 1)

		return self
	end

	local function RandomizeDampening(self, change : number) : any
		DampeningScale = 1 + change * (math.random() * 2 - 1)

		return self
	end

	local function Destroy()
		AnimationScheduler.Remove(Step)
		IsSleeping = true
		Parts = nil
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
		RandomizeSpeed = RandomizeSpeed,
		RandomizeDampening = RandomizeDampening,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
	}

	Follow(value, BucketInstance, function(newValue : any)
		SetTarget(nil, newValue)
	end)

	return ActiveValue
end, {Scoping = "Allowed"})
