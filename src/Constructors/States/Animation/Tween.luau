-- Constants
local EPSILON = 0.001

-- Services
local TweenService = game:GetService("TweenService")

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

local function ConvertValueToUnpackedTweens(value : any)
	local ValueType = typeof(value)
	local UnpackedValue = ValuePacker.UnpackValue(value, ValueType)

	for index, element in UnpackedValue do
		UnpackedValue[index] = {Position0 = element, Position1 = element, Tick0 = os.clock(),}
	end

	return UnpackedValue
end

local function GetTweenPosition(thisTween : any, thisTweenInformation : TweenInfo)
	local Alpha = math.clamp((os.clock() - thisTween.Tick0) / thisTweenInformation.Time, 0, 1)
	local UnitPosition = TweenService:GetValue(Alpha, thisTweenInformation.EasingStyle, thisTweenInformation.EasingDirection)
	local Position = thisTween.Position0 + (thisTween.Position1 - thisTween.Position0) * UnitPosition

	if math.abs(Position) <= EPSILON then
		Position = 0
	elseif math.abs(Position - thisTween.Position0) <= EPSILON then
		Position = thisTween.Position0
	end

	return Position, Alpha
end

return function(value : any, tweenInformation : any)
	local CurrentTarget = GetValue(value)
	local ValueType = typeof(CurrentTarget)
	local UnpackedTweens = ConvertValueToUnpackedTweens(CurrentTarget)
	local BucketInstance = Bucket.new()
	local AttachedSignal = Signal.new()
	local CurrentValue = CurrentTarget
	local LastValue = CurrentTarget
	local IsSleeping = false
	local ActiveValue : any
	local FrameConnection = nil

	-- PreRender is connected only while the tween is moving.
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
		if IsSleeping or BucketInstance == nil or UnpackedTweens == nil then
			return
		end

		local PackedValues = {}
		local CurrentTweenInformation = GetValue(tweenInformation)
		local IsSettled = true

		-- Each part of a value is separated into separate tweens, just like springs. For example, a Vector3 is three separate tweens.
		for index, thisTween in UnpackedTweens do
			local Position, Alpha = GetTweenPosition(thisTween, CurrentTweenInformation)

			-- Snap to value based on epsilon to prevent forever retargeting
			if Alpha < 1 or math.abs(Position - thisTween.Position1) > EPSILON then
				IsSettled = false
			end

			PackedValues[index] = Position
		end

		CurrentValue = ValuePacker.PackValue(PackedValues, ValueType)

		if IsSettled then
			IsSleeping = true
		end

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

	local TweenObject = {
		__SEAM_OBJECT = Symbol.new("Tween"),
		AttachedToInstance = AttachedSignal,
	}

	function TweenObject.Destroy()
		UnpackedTweens = nil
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
				Wake()
				CurrentTarget = GetValue(newValue)
				local CurrentTweenInformation = GetValue(tweenInformation)

				local UnpackedTargetValue = ValuePacker.UnpackValue(CurrentTarget, ValueType)

				for thisIndex, thisTween in UnpackedTweens do
					local CurrentPosition = GetTweenPosition(thisTween, CurrentTweenInformation)
					thisTween.Position0 = CurrentPosition
					thisTween.Position1 = UnpackedTargetValue[thisIndex]
					thisTween.Tick0 = os.clock()
				end
			elseif index == "Value" then
				Wake()
				local UnpackedValue = ValuePacker.UnpackValue(newValue, ValueType)

				for thisIndex, thisTween in UnpackedTweens do
					thisTween.Position0 = UnpackedValue[thisIndex]
					thisTween.Position1 = UnpackedValue[thisIndex]
					thisTween.Tick0 = os.clock()
				end
			elseif index == "TweenInfo" then
				Wake()
				tweenInformation = newValue
			end
		end,
	})

	if typeof(value) == "table" and value.__SEAM_OBJECT then
		value(ActiveValue, "Target")
	end

	ConnectFrame()

	return ActiveValue
end
