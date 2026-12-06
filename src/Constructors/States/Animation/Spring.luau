-- Constants
local EPSILON = 0.001

-- Imports
local Constructors = script.Parent.Parent.Parent
local Modules = Constructors.Parent.Modules
local Graph = require(Modules.Graph)
local GetValue = require(Constructors.Utilities.GetValue)
local StateManager = require(Modules.StateManager)
local ValuePacker = require(Modules.ValuePacker)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local IsValueChanged = require(Modules.IsValueChanged)
local Symbol = require(Modules.Symbol)
local UpdateSignals = require(Modules.UpdateSignals)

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

	local Value0 = {
		HighSpeedTime * Cosine + Dampening * Sine,
		1 - (HighSpeedTime * Cosine + Dampening * Sine),
		Sine / Speed,
	}

	local Value1 = {
		-Speed * Sine,
		Speed * Sine,
		HighSpeedTime * Cosine - Dampening * Sine,
	}

	local Position = Value0[1] * oldPosition + Value0[2] * target + Value0[3] * oldVelocity
	local Velocity = Value1[1] * oldPosition + Value1[2] * target + Value1[3] * oldVelocity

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
	local BucketInstance = Bucket.new()
	local AttachedSignal = Signal.new()
	local CurrentValue = CurrentTarget
	local LastValue = CurrentTarget
	local IsSleeping = false
	local ActiveValue : any
	local FrameConnection = nil

	-- PreRender is connected only while the spring is moving.
	local function DisconnectFrame()
		local Connection = FrameConnection

		if Connection == nil then
			return
		end

		FrameConnection = nil

		if BucketInstance ~= nil then
			BucketInstance:Remove(Connection)
		end

		Connection:Disconnect()
	end

	local function Step()
		if IsSleeping or BucketInstance == nil or UnpackedSprings == nil then
			return
		end

		local PackedValues = {}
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

		if IsSleeping then
			DisconnectFrame()
		end
	end

	local function ConnectFrame()
		if FrameConnection ~= nil or BucketInstance == nil then
			return
		end

		FrameConnection = UpdateSignals.OnFramePreUpdate:Connect(Step)
		BucketInstance:Add(FrameConnection)
	end

	local function Wake()
		IsSleeping = false
		ConnectFrame()
	end

	local SpringObject = {
		__SEAM_OBJECT = Symbol.new("Spring"),
		AttachedToInstance = AttachedSignal,
	}

	function SpringObject.Destroy()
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
				local PackedValues = {}

				for thisIndex, thisSpring in UnpackedSprings do
					local _, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					PackedValues[thisIndex] = Velocity
				end

				return ValuePacker.PackValue(PackedValues, ValueType)
			elseif index == "Speed" then
				return speed
			elseif index == "Dampening" then
				return dampening
			end

			return SpringObject[index]
		end,

		__newindex = function(_, index, newValue)
			if index == "Target" then
				Wake()
				CurrentTarget = GetValue(newValue)

				local UnpackedNewValue = ValuePacker.UnpackValue(CurrentTarget, ValueType)

				for thisIndex, thisSpring in UnpackedSprings do
					local Position, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					thisSpring.StartingPosition = Position
					thisSpring.Velocity = Velocity
					thisSpring.StartingTime = os.clock()
					thisSpring.Target = UnpackedNewValue[thisIndex]
				end
			elseif index == "Value" then
				Wake()
				local UnpackedNewValue = ValuePacker.UnpackValue(newValue, ValueType)

				for thisIndex, thisSpring in UnpackedSprings do
					local _, Velocity = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					thisSpring.StartingPosition = UnpackedNewValue[thisIndex]
					thisSpring.Velocity = Velocity
					thisSpring.StartingTime = os.clock()
				end
			elseif index == "Dampening" then
				Wake()
				dampening = newValue
			elseif index == "Speed" then
				Wake()
				speed = newValue
			elseif index == "Velocity" then
				Wake()
				local UnpackedNewValue = ValuePacker.UnpackValue(newValue, ValueType)

				for thisIndex, thisSpring in UnpackedSprings do
					local Position, _ = GetPositionAndVelocity(thisSpring.StartingPosition, thisSpring.Velocity, thisSpring.Target, GetValue(dampening), GetValue(speed), thisSpring.StartingTime)

					thisSpring.Velocity = UnpackedNewValue[thisIndex]
					thisSpring.StartingPosition = Position
					thisSpring.StartingTime = os.clock()
				end
			end
		end,
	})

	if typeof(value) == "table" and value.__SEAM_OBJECT then
		value(ActiveValue, "Target")
	end

	ConnectFrame()

	return ActiveValue
end
