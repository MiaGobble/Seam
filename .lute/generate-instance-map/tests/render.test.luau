--[[
	lute test .lute/generate-instance-map/tests/render.test.luau

	Rendering the generated module (render.luau): the Classes/ClassNames layout existing users rely on, and the
	optional Properties, Property<T> and AncestorClasses exports.
]]

-- Constants
const FIXTURE = ".lute/generate-instance-map/tests/fixtures/apiDump.json" -- Relative to the repository root, where tests run from

-- Imports
const fs = require("@std/fs")
const json = require("@std/json")
const test = require("@std/test")

const Dump = require("../dump")
const Render = require("../render")

const function LoadClassIndex() : Dump.ClassIndex
	return Dump.IndexClasses(Dump.Parse(json.deserialize(fs.readFileToString(FIXTURE))) :: Dump.ApiDump)
end

const function RenderModule(overrides : {[string] : any}?) : (string, {string})
	const Options : any = {
		Command = "generate-instance-map -p",
		ClassNames = {"Frame", "TextLabel"},
		ClassIndex = LoadClassIndex(),
	}
	for key, value in overrides or {} do
		Options[key] = value
	end

	return Render.RenderModule(Options)
end

test.suite("render", function(suite)
	suite:case("quotes every table key", function(assert)
		assert.eq(Render.FormatTableKey("Name"), '["Name"]')
		assert.eq(Render.FormatTableKey("Odd Name"), '["Odd Name"]')
		assert.eq(Render.FormatTableKey("end"), '["end"]')
		assert.eq(Render.FormatTableKey('"TODO" Color'), '["\\"TODO\\" Color"]')
	end)

	suite:case("renders Classes and ClassNames without properties", function(assert)
		const Source, Warnings = RenderModule()
		assert.eq(#Warnings, 0)
		assert.strContains(Source, "generate-instance-map -p")
		assert.strContains(Source, 'export type Classes = {\n\t["Frame"]: Frame,\n\t["TextLabel"]: TextLabel,\n}')
		assert.strContains(Source, 'export type ClassNames = \n\t| "Frame"\n\t| "TextLabel"\n\nreturn nil')
		assert.eq(string.find(Source, "Properties", 1, true), nil)
	end)

	suite:case("renders a string ClassNames for an empty selection", function(assert)
		const Source = RenderModule({ClassNames = {}})
		assert.strContains(Source, "export type ClassNames = \nstring")
	end)

	suite:case("renders properties for the classes and their ancestors", function(assert)
		const Source = RenderModule({IncludesProperties = true, PropertyWrapper = "T | {Value: any}"})
		assert.strContains(Source, 'export type AncestorClasses = {\n\t["GuiObject"]: GuiObject,\n\t["Instance"]: Instance,\n}')
		assert.strContains(Source, "export type Property<T> = T | {Value: any}")
		assert.strContains(Source, '\t["Frame"]: {\n\t\tread ["Archivable"]: Property<boolean>?,')
		assert.strContains(Source, '\t\tread ["Style"]: Property<Enum.FrameStyle>?,')
		assert.strContains(Source, '\t\tread ["NextSelectionUp"]: Property<GuiObject>?,')
		assert.strContains(Source, '\t\tread ["Odd Name"]: Property<number>?,')
		assert.strContains(Source, '\t\tread ["end"]: Property<number>?,')
		assert.strContains(Source, '\t["Instance"]: {\n\t\tread ["Archivable"]: Property<boolean>?,\n\t\tread ["Name"]: Property<string>?,')
		assert.eq(string.find(Source, "ContentText", 1, true), nil)
		assert.eq(string.find(Source, "DataCost", 1, true), nil)
	end)

	suite:case("defaults the property wrapper to T", function(assert)
		const Source = RenderModule({IncludesProperties = true})
		assert.strContains(Source, "export type Property<T> = T\n")
	end)

	suite:case("warns about properties whose type falls back to any", function(assert)
		const Source, Warnings = RenderModule({IncludesProperties = true})
		assert.strContains(Source, '\t\tread ["Mystery"]: Property<any>?,')
		assert.eq(#Warnings, 1)
		assert.strContains(Warnings[1], "TextLabel.Mystery has unknown type DataType:Mystery")
	end)
end)
