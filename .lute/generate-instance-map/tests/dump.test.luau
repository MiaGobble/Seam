--[[
	lute test .lute/generate-instance-map/tests/dump.test.luau

	Selecting classes (dump.luau) by name, superclass and tags, and collecting the properties a script can set:
	inherited, sorted, without read-only, deprecated, non-scriptable or privileged ones.
]]

-- Constants
const FIXTURE = ".lute/generate-instance-map/tests/fixtures/apiDump.json" -- Relative to the repository root, where tests run from

-- Imports
const fs = require("@std/fs")
const json = require("@std/json")
const test = require("@std/test")

const Dump = require("../dump")

const function LoadClassIndex() : Dump.ClassIndex
	const Parsed = Dump.Parse(json.deserialize(fs.readFileToString(FIXTURE)))
	if not Parsed then
		error("The fixture should parse")
	end

	return Dump.IndexClasses(Parsed)
end

const function JoinPropertyNames(properties : {Dump.Property}) : string
	const Names = {}
	for _, property in properties do
		table.insert(Names, property.Name)
	end

	return table.concat(Names, ",")
end

test.suite("dump", function(suite)
	suite:case("rejects JSON without a Classes list", function(assert)
		const Parsed, ParseError = Dump.Parse({Version = 1} :: any)
		assert.eq(Parsed, nil)
		assert.strContains(ParseError :: string, "Classes")
	end)

	suite:case("selects every class without filters, sorted", function(assert)
		const Selected = Dump.SelectClasses(LoadClassIndex(), {})
		assert.eq(table.concat(Selected, ","), "Frame,GuiObject,Instance,TextLabel,Workspace")
	end)

	suite:case("filters by tags, negated or not", function(assert)
		const ClassIndex = LoadClassIndex()
		const Creatable = Dump.SelectClasses(ClassIndex, {Tags = {{Value = "NotCreatable", IsNegated = true}}})
		assert.eq(table.concat(Creatable, ","), "Frame,TextLabel")

		const Services = Dump.SelectClasses(ClassIndex, {Tags = {{Value = "Service", IsNegated = false}}})
		assert.eq(table.concat(Services, ","), "Workspace")
	end)

	suite:case("filters by class and superclass", function(assert)
		const ClassIndex = LoadClassIndex()
		assert.eq(table.concat(Dump.SelectClasses(ClassIndex, {Classes = {"Frame", "Workspace"}}), ","), "Frame,Workspace")
		assert.eq(
			table.concat(Dump.SelectClasses(ClassIndex, {Superclasses = {"GuiObject"}}), ","),
			"Frame,GuiObject,TextLabel"
		)
	end)

	suite:case("reports unknown class names once", function(assert)
		const UnknownNames = Dump.FindUnknownClasses(LoadClassIndex(), {Classes = {"Frame", "Nope"}, Superclasses = {"Nope"}})
		assert.eq(table.concat(UnknownNames, ","), "Nope")
	end)

	suite:case("lists a class and its ancestors, nearest first", function(assert)
		assert.eq(table.concat(Dump.GetAncestry(LoadClassIndex(), "TextLabel"), ","), "TextLabel,GuiObject,Instance")
	end)

	suite:case("collects writable properties, inherited ones included", function(assert)
		const ClassIndex = LoadClassIndex()
		assert.eq(
			JoinPropertyNames(Dump.GetWritableProperties(ClassIndex, "Frame")),
			"Archivable,Name,NextSelectionUp,Parent,Size,Style,Visible"
		)
		-- Hidden but scriptable properties (Font) are kept; ReadOnly, NotScriptable, Deprecated and privileged ones aren't
		assert.eq(
			JoinPropertyNames(Dump.GetWritableProperties(ClassIndex, "TextLabel")),
			"Archivable,Font,Mystery,Name,NextSelectionUp,Odd Name,Parent,Size,Text,Visible,end"
		)
	end)

	suite:case("prefers a subclass's declaration of a property", function(assert)
		for _, property in Dump.GetWritableProperties(LoadClassIndex(), "TextLabel") do
			if property.Name ~= "Size" then
				continue
			end

			assert.eq(property.Owner, "TextLabel")
			assert.eq(property.ValueType.Name, "Vector2")
		end
	end)
end)
