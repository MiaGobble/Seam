--[[
	Reads the Roblox API dump and selects the classes and properties to generate types for.

	The dump comes from Roblox-Client-Tracker (https://github.com/MaximumADHD/Roblox-Client-Tracker). Only the fields
	this tool reads are typed below.

	Example:
	```luau
	const ClassIndex = Dump.IndexClasses(Dump.Parse(DecodedJson))
	const ClassNames = Dump.SelectClasses(ClassIndex, {Tags = {{Value = "Service", IsNegated = true}}})
	const Properties = Dump.GetWritableProperties(ClassIndex, "Frame")
	```
]]

const Dump = {}

-- Types
export type ValueType = {
	Name : string,
	Category : string,
}

export type MemberInfo = {
	MemberType : string,
	Name : string,
	ValueType : ValueType?,
	Security : (string | {Read : string, Write : string})?, -- Properties use the table form, other members may use a string
	Tags : {string}?,
}

export type ClassInfo = {
	Name : string,
	Superclass : string,
	Members : {MemberInfo},
	Tags : {string}?,
}

export type ApiDump = {
	Classes : {ClassInfo},
}

export type ClassIndex = {[string] : ClassInfo}

export type TagFilter = {
	Value : string,
	IsNegated : boolean, -- Whether classes with this tag are excluded instead of required
}

export type ClassFilter = {
	Classes : {string}?, -- Only these classes
	Superclasses : {string}?, -- Only these classes and their subclasses
	Tags : {TagFilter}?,
}

export type Property = {
	Name : string,
	ValueType : ValueType,
	Owner : string, -- The class that declares the property, which may be an ancestor of the class it was collected for
}

-- Constants
const EXCLUDED_PROPERTY_TAGS = {"ReadOnly", "NotScriptable", "Deprecated"} -- Properties with these can't be set from a script

-- Imports
const json = require("@std/json")

const function HasTag(tags : {string}?, tag : string) : boolean
	return tags ~= nil and table.find(tags, tag) ~= nil
end

const function CreateSet(list : {string}) : {[string] : true}
	const Set : {[string] : true} = {}
	for _, value in list do
		Set[value] = true
	end

	return Set
end

const function InheritsFromAny(classIndex : ClassIndex, className : string, superclasses : {[string] : true}) : boolean
	local Node : ClassInfo? = classIndex[className]
	while Node do
		if superclasses[Node.Name] then
			return true
		end
		Node = classIndex[Node.Superclass]
	end

	return false
end

--[=[
	Checks that decoded JSON has the shape of an API dump.

	@param decoded json.Value -- The decoded API dump
	@return ApiDump? -- The dump, or nil if it isn't one
	@return string? -- The error message when it isn't
]=]
function Dump.Parse(decoded : json.Value) : (ApiDump?, string?)
	if type(decoded) ~= "table" or type((decoded :: any).Classes) ~= "table" then
		return nil, "the API dump has no 'Classes' list"
	end

	return decoded :: any, nil
end

--[=[
	Maps each class name in the dump to its class.

	@param apiDump ApiDump -- The parsed dump
	@return ClassIndex -- The classes by name
]=]
function Dump.IndexClasses(apiDump : ApiDump) : ClassIndex
	const Index : ClassIndex = {}
	for _, class in apiDump.Classes do
		Index[class.Name] = class
	end

	return Index
end

--[=[
	Finds the names given in `filter.Classes` and `filter.Superclasses` that aren't in the dump.

	@param classIndex ClassIndex -- The classes by name
	@param filter ClassFilter -- The filter whose names to check
	@return {string} -- The unknown names, each listed once
]=]
function Dump.FindUnknownClasses(classIndex : ClassIndex, filter : ClassFilter) : {string}
	const UnknownNames : {string} = {}
	for _, list in {filter.Classes or {}, filter.Superclasses or {}} do
		for _, name in list do
			if not classIndex[name] and not table.find(UnknownNames, name) then
				table.insert(UnknownNames, name)
			end
		end
	end

	return UnknownNames
end

--[=[
	Selects the classes that pass `filter`, sorted by name.

	A class passes when it's listed in `filter.Classes`, or inherits from one of `filter.Superclasses` (when neither is
	given, every class does), and it matches every tag filter.

	@param classIndex ClassIndex -- The classes by name
	@param filter ClassFilter -- Which classes to keep
	@return {string} -- The selected class names
]=]
function Dump.SelectClasses(classIndex : ClassIndex, filter : ClassFilter) : {string}
	const ClassSet = if filter.Classes then CreateSet(filter.Classes) else nil
	const SuperclassSet = if filter.Superclasses then CreateSet(filter.Superclasses) else nil

	const Selected : {string} = {}
	for className, class in classIndex do
		const IsListed = (ClassSet and ClassSet[className])
			or (SuperclassSet and InheritsFromAny(classIndex, className, SuperclassSet))
			or (ClassSet == nil and SuperclassSet == nil)
		if not IsListed then
			continue
		end

		local DoTagsMatch = true
		for _, tagFilter in filter.Tags or {} do
			if HasTag(class.Tags, tagFilter.Value) == tagFilter.IsNegated then
				DoTagsMatch = false
				break
			end
		end

		if DoTagsMatch then
			table.insert(Selected, className)
		end
	end

	table.sort(Selected)
	return Selected
end

--[=[
	Returns whether a script running at the default security level can set the property.

	@param member MemberInfo -- The class member to check
	@return boolean -- Whether it's a property a script can set
]=]
function Dump.IsWritable(member : MemberInfo) : boolean
	if member.MemberType ~= "Property" or member.ValueType == nil then
		return false
	end

	for _, tag in EXCLUDED_PROPERTY_TAGS do
		if HasTag(member.Tags, tag) then
			return false
		end
	end

	const Security = member.Security
	if type(Security) == "table" then
		return Security.Read == "None" and Security.Write == "None"
	end

	return Security == nil or Security == "None"
end

--[=[
	Gets `className` followed by its ancestors, nearest first.

	@param classIndex ClassIndex -- The classes by name
	@param className string -- The class to start from
	@return {string} -- The class name and its ancestors' names
]=]
function Dump.GetAncestry(classIndex : ClassIndex, className : string) : {string}
	const Chain : {string} = {}
	local Node : ClassInfo? = classIndex[className]
	while Node do
		table.insert(Chain, Node.Name)
		Node = classIndex[Node.Superclass]
	end

	return Chain
end

--[=[
	Collects the properties of `className` that a script can set, including inherited ones, sorted by name.

	A property declared again by a subclass is listed once, with the subclass's declaration.

	@param classIndex ClassIndex -- The classes by name
	@param className string -- The class to collect properties for
	@return {Property} -- The writable properties
]=]
function Dump.GetWritableProperties(classIndex : ClassIndex, className : string) : {Property}
	const Properties : {Property} = {}
	const SeenNames : {[string] : true} = {}

	local Node : ClassInfo? = classIndex[className]
	while Node do
		for _, member in Node.Members do
			if not SeenNames[member.Name] and Dump.IsWritable(member) then
				SeenNames[member.Name] = true
				table.insert(Properties, {
					Name = member.Name,
					ValueType = member.ValueType :: ValueType,
					Owner = Node.Name,
				})
			end
		end
		Node = classIndex[Node.Superclass]
	end

	table.sort(Properties, function(first : Property, second : Property)
		return first.Name < second.Name
	end)

	return Properties
end

return Dump
