--[[
	Converts API dump value types to Luau type syntax.

	The result has to resolve both in Roblox Studio and in luau-lsp's definition files, which don't always agree on
	names: luau-lsp declares `ContentId` and `ProtectedString`, for example, but those are plain strings at runtime, so
	they're written as `string`. Enums use the `Enum.<Name>` form, which both understand.

	Example:
	```luau
	LuauType.FromValueType({Name = "AutomaticSize", Category = "Enum"}, ClassIndex) -- "Enum.AutomaticSize"
	LuauType.FromValueType({Name = "int64", Category = "Primitive"}, ClassIndex) -- "number"
	```
]]

const LuauType = {}

-- Constants
const PRIMITIVES = table.freeze({
	bool = "boolean",
	int = "number",
	int64 = "number",
	float = "number",
	double = "number",
	string = "string",
} :: {[string] : string})

-- Data types that exist under the same name as Luau globals
const DATA_TYPES = table.freeze({
	Axes = true,
	BrickColor = true,
	CFrame = true,
	Color3 = true,
	ColorSequence = true,
	Content = true,
	DateTime = true,
	Faces = true,
	Font = true,
	NumberRange = true,
	NumberSequence = true,
	Path2DControlPoint = true,
	PhysicalProperties = true,
	Ray = true,
	Rect = true,
	Region3 = true,
	Region3int16 = true,
	SecurityCapabilities = true,
	UDim = true,
	UDim2 = true,
	Vector2 = true,
	Vector2int16 = true,
	Vector3 = true,
	Vector3int16 = true,
} :: {[string] : boolean})

-- Data types stored as strings
const STRING_DATA_TYPES = table.freeze({
	BinaryString = true,
	ContentId = true,
	ProtectedString = true,
	SharedString = true,
} :: {[string] : boolean})

const FALLBACK = "any" -- Written for value types this module doesn't know, so the output still type checks

-- Imports
const Dump = require("./dump")

LuauType.FALLBACK = FALLBACK

--[=[
	Returns the Luau type for an API dump value type.

	@param valueType Dump.ValueType -- The value type from the API dump
	@param classIndex Dump.ClassIndex -- Used to check that class-typed values name a class the dump knows
	@return string -- The Luau type
	@return boolean -- Whether it's a fallback for an unrecognized value type
]=]
function LuauType.FromValueType(valueType : Dump.ValueType, classIndex : Dump.ClassIndex) : (string, boolean)
	const Name, Category = valueType.Name, valueType.Category

	if Category == "Primitive" then
		const Primitive = PRIMITIVES[Name]
		if Primitive then
			return Primitive, false
		end
	elseif Category == "DataType" then
		if DATA_TYPES[Name] then
			return Name, false
		elseif STRING_DATA_TYPES[Name] then
			return "string", false
		end
	elseif Category == "Enum" then
		return `Enum.{Name}`, false
	elseif Category == "Class" then
		if classIndex[Name] then
			return Name, false
		end
	end

	return FALLBACK, true
end

return LuauType
