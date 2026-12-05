--[[
	Renders the generated Luau module.

	The module always exports `Classes`, mapping class names to their types, and `ClassNames`, a union of the names.

	With `IncludesProperties` set it also exports `Properties`, mapping class names to a table of the properties a
	script can set on them (inherited ones included), for the selected classes and their ancestors, and
	`AncestorClasses`, mapping those ancestors' names to their types. Each property's type is wrapped in the exported
	`Property<T>` alias, `PropertyWrapper` or `T` by default, and made optional and read-only, so that a table literal
	setting some of them checks against it. Precomputing this here saves type functions from walking the class
	hierarchy on every use.

	Each class gets its full table, rather than intersecting tables shared with its ancestors: that would make the
	module smaller and faster to check against, but type errors would then name the whole intersection instead of the
	expected type of the property.

	Example:
	```luau
	const Source, Warnings = Render.RenderModule({
		Command = "generate-instance-map -p",
		ClassNames = {"Frame"},
		ClassIndex = ClassIndex,
		IncludesProperties = true,
	})
	```
]]

const Render = {}

-- Imports
const Dump = require("./dump")
const LuauType = require("./luauType")

-- Types extended
export type Options = {
	Command : string, -- The command line that generated the module, recorded in its header
	ClassNames : {string},
	ClassIndex : Dump.ClassIndex,
	IncludesProperties : boolean?,
	PropertyWrapper : string?, -- A Luau type in terms of `T`, the property's type
}

const function FormatHeader(command : string) : string
	return `--[[\z
		\n\tThis file was auto-generated using generate-instance-map:\z
		\n\t{command}\z
		\n\t\z
		\n\tDo not manually edit!\z
		\n]]\n`
end

const function FormatPropertyLine(property : Dump.Property, indent : string, options : Options, warnings : {string}) : string
	const ValueType, IsFallback = LuauType.FromValueType(property.ValueType, options.ClassIndex)
	if IsFallback then
		const ShownType = `{property.ValueType.Category}:{property.ValueType.Name}`
		table.insert(warnings, `{property.Owner}.{property.Name} has unknown type {ShownType}, using {ValueType}`)
	end

	return `{indent}read {Render.FormatTableKey(property.Name)}: Property<{ValueType}>?,`
end

--[=[
	Gets the ancestors of the selected classes that aren't selected themselves, sorted by name.

	@param options Options -- The render options, with the selected classes
	@return {string} -- The ancestors' names
]=]
const function GetAncestorClasses(options : Options) : {string}
	const SelectedNames : {[string] : true} = {}
	for _, className in options.ClassNames do
		SelectedNames[className] = true
	end

	const Ancestors : {string} = {}
	const SeenNames : {[string] : true} = {}
	for _, className in options.ClassNames do
		for _, ancestor in Dump.GetAncestry(options.ClassIndex, className) do
			if not SelectedNames[ancestor] and not SeenNames[ancestor] then
				SeenNames[ancestor] = true
				table.insert(Ancestors, ancestor)
			end
		end
	end

	table.sort(Ancestors)
	return Ancestors
end

const function RenderProperties(options : Options, lines : {string}, warnings : {string})
	const Ancestors = GetAncestorClasses(options)

	table.insert(lines, "")
	table.insert(lines, "-- Superclasses of the classes in 'Classes', which 'Properties' also has entries for")
	table.insert(lines, "export type AncestorClasses = {")
	for _, className in Ancestors do
		table.insert(lines, `\t["{className}"]: {className},`)
	end
	table.insert(lines, "}")

	table.insert(lines, "")
	table.insert(lines, "-- Wraps the type of each property in 'Properties'")
	table.insert(lines, `export type Property<T> = {options.PropertyWrapper or "T"}`)
	table.insert(lines, "")

	const ClassNames = table.clone(options.ClassNames)
	table.move(Ancestors, 1, #Ancestors, #ClassNames + 1, ClassNames)
	table.sort(ClassNames)

	table.insert(lines, "export type Properties = {")
	for _, className in ClassNames do
		table.insert(lines, `\t["{className}"]: \{`)
		for _, property in Dump.GetWritableProperties(options.ClassIndex, className) do
			table.insert(lines, FormatPropertyLine(property, "\t\t", options, warnings))
		end
		table.insert(lines, "\t},")
	end
	table.insert(lines, "}")
end

--[=[
	Formats `name` as a table type key. Keys are always quoted, so names that aren't identifiers (with spaces, or
	reserved words like `end`) need no special case.

	@param name string -- The key
	@return string -- The key in brackets, quoted
]=]
function Render.FormatTableKey(name : string) : string
	return `[{string.format("%q", name)}]`
end

--[=[
	Renders the module source.

	@param options Options -- What to render
	@return string -- The source
	@return {string} -- Warnings about properties whose types fell back to `any`
]=]
function Render.RenderModule(options : Options) : (string, {string})
	const Lines = {FormatHeader(options.Command), "export type Classes = {"}
	const Warnings : {string} = {}

	for _, className in options.ClassNames do
		table.insert(Lines, `\t["{className}"]: {className},`)
	end

	table.insert(Lines, "}\n")
	table.insert(Lines, "export type ClassNames = ")

	for _, className in options.ClassNames do
		table.insert(Lines, `\t| "{className}"`)
	end

	-- Failsafe to prevent a syntax error
	if not options.ClassNames[1] then
		table.insert(Lines, "string")
	end

	if options.IncludesProperties then
		RenderProperties(options, Lines, Warnings)
	end

	table.insert(Lines, "\nreturn nil")

	return table.concat(Lines, "\n"), Warnings
end

return Render
