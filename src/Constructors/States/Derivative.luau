-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local AnimationScheduler = require(Modules.AnimationScheduler)
local CreateOutputState = require(Modules.CreateOutputState)
local Descriptions = require(Modules.Descriptions)
local Follow = require(Modules.Follow)
local GetValue = require(Constructors.Utilities.GetValue)
local Types = require(Modules.Types)
local ValuePacker = require(Modules.ValuePacker)

-- Constants
const FIRST_FRAME_TIME = 1 / 60 -- The shortest time a first change is measured over, because nothing timed the frame before it
const POSITION_PROPERTIES = {
	BasePart = "Position",
	Attachment = "WorldPosition",
	GuiObject = "AbsolutePosition",
}

-- Types that can hold any rate. Others limit their numbers, such as NumberRange, so their rate is a list of numbers.
const RATE_TYPES = {
	number = true,
	UDim = true,
	UDim2 = true,
	Vector2 = true,
	Vector3 = true,
}

local function GetPositionProperty(mover : Instance) : string
	for className, propertyName in POSITION_PROPERTIES do
		if mover:IsA(className) then
			return propertyName
		end
	end

	error(`Derivative can't follow a {mover.ClassName}. Expected a BasePart, Attachment, GuiObject, or state`)
end

local function GetCFrameRate(previous : CFrame, current : CFrame, timePassed : number) : CFrame
	local LinearRate = CFrame.new((current.Position - previous.Position) / timePassed)
	local Axis, Angle = (current.Rotation * previous.Rotation:Inverse()):ToAxisAngle()

	if Angle == 0 then
		return LinearRate
	end

	return LinearRate * CFrame.fromAxisAngle(Axis, Angle / timePassed)
end

-- How much a value changes per second, or nil if it has no rate, such as a string
local function GetRate(previous : any, current : any, timePassed : number) : any
	local ValueType = typeof(current)

	if typeof(previous) ~= ValueType then
		return nil
	elseif ValueType == "CFrame" then
		return GetCFrameRate(previous, current, timePassed)
	elseif ValueType == "Color3" then
		return Color3.new((current.R - previous.R) / timePassed, (current.G - previous.G) / timePassed, (current.B - previous.B) / timePassed)
	end

	local UnpackedPrevious = ValuePacker.UnpackValue(previous, ValueType)
	local Rates = {}

	for index, element in ValuePacker.UnpackValue(current, ValueType) do
		Rates[index] = (element - UnpackedPrevious[index]) / timePassed
	end

	if next(Rates) == nil then
		return nil
	end

	return if RATE_TYPES[ValueType] then ValuePacker.PackValue(Rates, ValueType) else Rates
end

return Descriptions.Describe(function(mover : any) : Types.BaseState<any>
	-- Instances can move without telling anyone, so they are read every frame. States say when they change.
	local PositionProperty = if typeof(mover) == "Instance" then GetPositionProperty(mover) else nil
	local LatestValue = if PositionProperty ~= nil then mover[PositionProperty] else GetValue(mover)
	local LastValue = LatestValue
	local LastTime = os.clock()
	local IsFirstChange = false
	local ActiveDerivative, BucketInstance, Publish = CreateOutputState("Derivative", GetRate(LastValue, LastValue, 1))

	-- Sleeps once a state stops changing
	local function Step() : boolean
		local Now = os.clock()
		local TimePassed = Now - LastTime

		if IsFirstChange then
			TimePassed = math.max(TimePassed, FIRST_FRAME_TIME)
			IsFirstChange = false
		end

		if TimePassed <= 0 then
			return false
		end

		if PositionProperty ~= nil then
			LatestValue = mover[PositionProperty]
		end

		local IsResting = LatestValue == LastValue

		Publish(GetRate(LastValue, LatestValue, TimePassed))
		LastValue = LatestValue
		LastTime = Now

		return IsResting and PositionProperty == nil
	end

	local function Stop()
		AnimationScheduler.Remove(Step)
	end

	-- The value is kept here instead of read in Step, so it does not matter which animation steps first in a frame
	Follow(mover, BucketInstance, function(newValue : any)
		LatestValue = newValue

		if not AnimationScheduler.IsActive(Step) then
			LastTime = os.clock()
			IsFirstChange = true
			AnimationScheduler.Add(Step)
		end
	end)

	if PositionProperty ~= nil then
		AnimationScheduler.Add(Step)

		BucketInstance:Add(mover.Destroying:Once(function()
			Stop()
			Publish(GetRate(LastValue, LastValue, 1))
		end))
	end

	BucketInstance:Add(Stop)

	return ActiveDerivative
end, {Scoping = "Allowed"})
