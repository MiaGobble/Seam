-- Constants
local EPSILON = 0.001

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
	local AttachedSignal = Signal.new()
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

	local SpringObject = {
		__SEAM_OBJECT = Symbol.new("Spring"),
		AttachedToInstance = AttachedSignal,
	}

	function SpringObject.Destroy()
		AnimationScheduler.Remove(Step)
		UnpackedSprings = nil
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
			elseif index == "Velocity" then
				local VelocityValues = {}

				for thisIndex, thisSpring in UnpackedSprings do
					local _, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					VelocityValues[thisIndex] = Velocity
				end

				return ValuePacker.PackValue(VelocityValues, ValueType)
			elseif index == "Speed" then
				return speed
			elseif index == "Dampening" then
				return dampening
			end

			return SpringObject[index]
		end,

		__newindex = function(_, index, newValue)
			if index == "Target" then
				CurrentTarget = GetValue(newValue)

				if not IsAnimatable then
					Publish(CurrentTarget)
					return
				end

				local UnpackedNewValue = ValuePacker.UnpackValue(CurrentTarget, ValueType)

				if IsSleeping then
					local IsSameTarget = true

					for thisIndex, thisSpring in UnpackedSprings do
						if thisSpring.Target ~= UnpackedNewValue[thisIndex] then
							IsSameTarget = false
							break
						end
					end

					-- A resting spring told to stay where it is has nothing to animate.
					if IsSameTarget then
						return
					end
				end

				for thisIndex, thisSpring in UnpackedSprings do
					local Position, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					thisSpring.StartingPosition = Position
					thisSpring.Velocity = Velocity
					thisSpring.StartingTime = os.clock()
					thisSpring.Target = UnpackedNewValue[thisIndex]
				end

				Wake()
			elseif index == "Value" then
				if not IsAnimatable then
					Publish(newValue)
					return
				end

				local UnpackedNewValue = ValuePacker.UnpackValue(newValue, ValueType)

				for thisIndex, thisSpring in UnpackedSprings do
					local _, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					thisSpring.StartingPosition = UnpackedNewValue[thisIndex]
					thisSpring.Velocity = Velocity
					thisSpring.StartingTime = os.clock()
				end

				Wake()
			elseif index == "Dampening" then
				dampening = newValue

				-- Only a moving spring changes course when its constants change.
				if not IsSleeping then
					Wake()
				end
			elseif index == "Speed" then
				speed = newValue

				if not IsSleeping then
					Wake()
				end
			elseif index == "Velocity" then
				local UnpackedNewValue = ValuePacker.UnpackValue(newValue, ValueType)

				for thisIndex, thisSpring in UnpackedSprings do
					local Position, _ = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					thisSpring.Velocity = UnpackedNewValue[thisIndex]
					thisSpring.StartingPosition = Position
					thisSpring.StartingTime = os.clock()
				end

				Wake()
			end
		end,
	})

	if typeof(value) == "table" and value.__SEAM_OBJECT then
		value(ActiveValue, "Target")
	end

	return ActiveValue
end
