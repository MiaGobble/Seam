--[[
	lute test .lute/generate-instance-map/tests/luauType.test.luau

	Converting API dump value types to Luau types (luauType.luau), including the fallback for unknown ones.
]]

-- Constants
const CLASS_INDEX : any = {Instance = {}, GuiObject = {}}

-- Imports
const test = require("@std/test")

const LuauType = require("../luauType")

test.suite("luauType", function(suite)
	suite:case("maps primitives", function(assert)
		const Cases : {[string] : string} = {bool = "boolean", int = "number", int64 = "number", float = "number", string = "string"}
		for name, expected in Cases do
			assert.eq(LuauType.FromValueType({Name = name, Category = "Primitive"}, CLASS_INDEX), expected)
		end
	end)

	suite:case("keeps data types and writes string-like ones as string", function(assert)
		assert.eq(LuauType.FromValueType({Name = "UDim2", Category = "DataType"}, CLASS_INDEX), "UDim2")
		assert.eq(LuauType.FromValueType({Name = "ContentId", Category = "DataType"}, CLASS_INDEX), "string")
		assert.eq(LuauType.FromValueType({Name = "ProtectedString", Category = "DataType"}, CLASS_INDEX), "string")
	end)

	suite:case("writes enums as Enum.<Name>", function(assert)
		assert.eq(LuauType.FromValueType({Name = "Font", Category = "Enum"}, CLASS_INDEX), "Enum.Font")
	end)

	suite:case("writes known classes by name", function(assert)
		assert.eq(LuauType.FromValueType({Name = "GuiObject", Category = "Class"}, CLASS_INDEX), "GuiObject")
	end)

	suite:case("falls back for unknown value types", function(assert)
		const Cases = {
			{Name = "Mystery", Category = "DataType"},
			{Name = "NotInDump", Category = "Class"},
			{Name = "void", Category = "Primitive"},
			{Name = "Tuple", Category = "Group"},
		}
		for _, valueType in Cases do
			const Result, IsFallback = LuauType.FromValueType(valueType, CLASS_INDEX)
			assert.eq(Result, LuauType.FALLBACK)
			assert.eq(IsFallback, true)
		end
	end)
end)
