-- Based on UnpackType and PackType from Elttob

local ValuePacker = {}

-- Types
type UnpackedValue = {[number] : number}
type Converter = {
	Pack : (unpackedValue : UnpackedValue) -> any,
	Unpack : (value : any) -> UnpackedValue,
}

-- Imports
local Oklab = require(script.Oklab) -- We use Oklab color space to make animating colors look more natural

local function PackNumber(unpackedValue : UnpackedValue) : number
	return unpackedValue[1]
end

local function UnpackNumber(value : number) : UnpackedValue
	return {value}
end

local function PackCFrame(unpackedValue : UnpackedValue) : CFrame
	return CFrame.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]) *
		CFrame.fromAxisAngle(Vector3.new(unpackedValue[4], unpackedValue[5], unpackedValue[6]).Unit, unpackedValue[7])
end

local function UnpackCFrame(value : CFrame) : UnpackedValue
	local Axis, Angle = value:ToAxisAngle()

	return {value.X, value.Y, value.Z, Axis.X, Axis.Y, Axis.Z, Angle}
end

local function PackColor3(unpackedValue : UnpackedValue) : Color3
	return Oklab.FromOklab(Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]), false)
end

local function UnpackColor3(value : Color3) : UnpackedValue
	local Lab = Oklab.ToOklab(value)

	return {Lab.X, Lab.Y, Lab.Z}
end

local function PackColorSequenceKeypoint(unpackedValue : UnpackedValue) : ColorSequenceKeypoint
	return ColorSequenceKeypoint.new(unpackedValue[4], Oklab.FromOklab(Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]), false))
end

local function UnpackColorSequenceKeypoint(value : ColorSequenceKeypoint) : UnpackedValue
	local Lab = Oklab.ToOklab(value.Value)

	return {Lab.X, Lab.Y, Lab.Z, value.Time}
end

local function PackDateTime(unpackedValue : UnpackedValue) : DateTime
	return DateTime.fromUnixTimestampMillis(unpackedValue[1])
end

local function UnpackDateTime(value : DateTime) : UnpackedValue
	return {value.UnixTimestampMillis}
end

local function PackNumberRange(unpackedValue : UnpackedValue) : NumberRange
	return NumberRange.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackNumberRange(value : NumberRange) : UnpackedValue
	return {value.Min, value.Max}
end

local function PackNumberSequenceKeypoint(unpackedValue : UnpackedValue) : NumberSequenceKeypoint
	return NumberSequenceKeypoint.new(unpackedValue[2], unpackedValue[1], unpackedValue[3])
end

local function UnpackNumberSequenceKeypoint(value : NumberSequenceKeypoint) : UnpackedValue
	return {value.Value, value.Time, value.Envelope}
end

local function PackPhysicalProperties(unpackedValue : UnpackedValue) : PhysicalProperties
	return PhysicalProperties.new(unpackedValue[1], unpackedValue[2], unpackedValue[3], unpackedValue[4], unpackedValue[5])
end

local function UnpackPhysicalProperties(value : PhysicalProperties) : UnpackedValue
	return {value.Density, value.Friction, value.Elasticity, value.FrictionWeight, value.ElasticityWeight}
end

local function PackRay(unpackedValue : UnpackedValue) : Ray
	return Ray.new(
		Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]),
		Vector3.new(unpackedValue[4], unpackedValue[5], unpackedValue[6])
	)
end

local function UnpackRay(value : Ray) : UnpackedValue
	return {value.Origin.X, value.Origin.Y, value.Origin.Z, value.Direction.X, value.Direction.Y, value.Direction.Z}
end

local function PackRect(unpackedValue : UnpackedValue) : Rect
	return Rect.new(unpackedValue[1], unpackedValue[2], unpackedValue[3], unpackedValue[4])
end

local function UnpackRect(value : Rect) : UnpackedValue
	return {value.Min.X, value.Min.Y, value.Max.X, value.Max.Y}
end

local function PackRegion3(unpackedValue : UnpackedValue) : Region3
	local Position = Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3])
	local HalfSize = Vector3.new(unpackedValue[4] / 2, unpackedValue[5] / 2, unpackedValue[6] / 2)

	return Region3.new(Position - HalfSize, Position + HalfSize)
end

local function UnpackRegion3(value : Region3) : UnpackedValue
	return {value.CFrame.X, value.CFrame.Y, value.CFrame.Z, value.Size.X, value.Size.Y, value.Size.Z}
end

local function PackRegion3int16(unpackedValue : UnpackedValue) : Region3int16
	return Region3int16.new(
		Vector3int16.new(unpackedValue[1], unpackedValue[2], unpackedValue[3]),
		Vector3int16.new(unpackedValue[4], unpackedValue[5], unpackedValue[6])
	)
end

local function UnpackRegion3int16(value : Region3int16) : UnpackedValue
	return {value.Min.X, value.Min.Y, value.Min.Z, value.Max.X, value.Max.Y, value.Max.Z}
end

local function PackUDim(unpackedValue : UnpackedValue) : UDim
	return UDim.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackUDim(value : UDim) : UnpackedValue
	return {value.Scale, value.Offset}
end

local function PackUDim2(unpackedValue : UnpackedValue) : UDim2
	return UDim2.new(unpackedValue[1], unpackedValue[2], unpackedValue[3], unpackedValue[4])
end

local function UnpackUDim2(value : UDim2) : UnpackedValue
	return {value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset}
end

local function PackVector2(unpackedValue : UnpackedValue) : Vector2
	return Vector2.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackVector2(value : Vector2) : UnpackedValue
	return {value.X, value.Y}
end

local function PackVector2int16(unpackedValue : UnpackedValue) : Vector2int16
	return Vector2int16.new(unpackedValue[1], unpackedValue[2])
end

local function UnpackVector2int16(value : Vector2int16) : UnpackedValue
	return {value.X, value.Y}
end

local function PackVector3(unpackedValue : UnpackedValue) : Vector3
	return Vector3.new(unpackedValue[1], unpackedValue[2], unpackedValue[3])
end

local function UnpackVector3(value : Vector3) : UnpackedValue
	return {value.X, value.Y, value.Z}
end

local function PackVector3int16(unpackedValue : UnpackedValue) : Vector3int16
	return Vector3int16.new(unpackedValue[1], unpackedValue[2], unpackedValue[3])
end

local function UnpackVector3int16(value : Vector3int16) : UnpackedValue
	return {value.X, value.Y, value.Z}
end

const CONVERTERS : {[string] : Converter} = {
	number = {Pack = PackNumber, Unpack = UnpackNumber},
	CFrame = {Pack = PackCFrame, Unpack = UnpackCFrame},
	Color3 = {Pack = PackColor3, Unpack = UnpackColor3},
	ColorSequenceKeypoint = {Pack = PackColorSequenceKeypoint, Unpack = UnpackColorSequenceKeypoint},
	DateTime = {Pack = PackDateTime, Unpack = UnpackDateTime},
	NumberRange = {Pack = PackNumberRange, Unpack = UnpackNumberRange},
	NumberSequenceKeypoint = {Pack = PackNumberSequenceKeypoint, Unpack = UnpackNumberSequenceKeypoint},
	PhysicalProperties = {Pack = PackPhysicalProperties, Unpack = UnpackPhysicalProperties},
	Ray = {Pack = PackRay, Unpack = UnpackRay},
	Rect = {Pack = PackRect, Unpack = UnpackRect},
	Region3 = {Pack = PackRegion3, Unpack = UnpackRegion3},
	Region3int16 = {Pack = PackRegion3int16, Unpack = UnpackRegion3int16},
	UDim = {Pack = PackUDim, Unpack = UnpackUDim},
	UDim2 = {Pack = PackUDim2, Unpack = UnpackUDim2},
	Vector2 = {Pack = PackVector2, Unpack = UnpackVector2},
	Vector2int16 = {Pack = PackVector2int16, Unpack = UnpackVector2int16},
	Vector3 = {Pack = PackVector3, Unpack = UnpackVector3},
	Vector3int16 = {Pack = PackVector3int16, Unpack = UnpackVector3int16},
}

-- Converts a value into a table
function ValuePacker.UnpackValue(value : any, valueType : string) : UnpackedValue
	local ValueConverter = CONVERTERS[valueType]

	if ValueConverter then
		return ValueConverter.Unpack(value)
	end

	return {}
end

-- Converts a table into a value
function ValuePacker.PackValue(unpackedValue : UnpackedValue, valueType : string) : any
	local ValueConverter = CONVERTERS[valueType]

	if ValueConverter then
		return ValueConverter.Pack(unpackedValue)
	end

	return nil
end

return ValuePacker
