local StyleSheet = {}

-- Types
type Properties = {[any] : any}
type Log = {[Instance] : Properties}
type StyleRule = {Selector : string, Properties : Properties}
type ScopeLike = {
	Bucket : any,
	AddObject : (self : ScopeLike, object : any) -> any,
	Destroy : (self : ScopeLike) -> (),
}
type StyleSheetInstance = {
	__SEAM_STYLESHEET_INSTANCE : any,
	Style : (self : StyleSheetInstance, selector : string) -> (Properties) -> (),
	Apply : (self : StyleSheetInstance, root : Instance) -> (),
	Unapply : (self : StyleSheetInstance, root : Instance) -> (),
	Destroy : (self : StyleSheetInstance) -> (),
}
type StyleSheetGroup = {
	__SEAM_STYLESHEET_GROUP : any,
	StyleSheets : {[any] : StyleSheetInstance},
	Apply : (self : StyleSheetGroup, instance : Instance, styleSheetKey : any) -> (),
}

-- Constants
const API_MESSAGE_NAME = "SEAM_STYLESHEET"
const API_MESSAGE_NAME_INSTANCE = "SEAM_STYLESHEET_INSTANCE"

-- Services
const CollectionService = game:GetService("CollectionService")

-- Imports
local Constructors = script.Parent.Parent
local Memory = Constructors.Memory
local Modules = Constructors.Parent.Modules
local Scope = require(Memory.Scope)
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)
local Descriptions = require(Modules.Descriptions)

-- Variables
local ActiveStyleSheets : {[Instance] : StyleSheetInstance} = {}

local function TrackResult(scope : ScopeLike, result : any)
	if result == nil then
		return
	end

	if typeof(result) == "Instance" then
		scope:AddObject(function()
			pcall(result.Destroy, result)
		end)

		return
	end

	if typeof(result) == "table" then
		if typeof(result.Destroy) == "function"
			or typeof(result.Disconnect) == "function"
			or typeof(result.destroy) == "function"
			or typeof(result.disconnect) == "function"
			or result.__SEAM_OBJECT
		then
			scope:AddObject(result)
			return
		end

		for _, item in result do
			TrackResult(scope, item)
		end

		return
	end

	scope:AddObject(result)
end

local function CapturePropertyLog(instance : Instance, properties : Properties, propertyLog : Log)
	if not propertyLog[instance] then
		propertyLog[instance] = {}
	end

	for propertyName in properties do
		if typeof(propertyName) ~= "string" then
			continue
		end

		if propertyLog[instance][propertyName] == nil then
			propertyLog[instance][propertyName] = (instance :: any)[propertyName]
		end
	end
end

local function ApplyProperties(instance : Instance, properties : Properties, scope : ScopeLike)
	for propertyName, value in properties do
		if typeof(propertyName) == "table" and typeof(propertyName.Bind) == "function" then
			TrackResult(scope, propertyName:Bind(instance, value))
			continue
		end

		if Descriptions.IsPropertyKey(propertyName) then
			TrackResult(scope, propertyName(instance, value))
			continue
		end

		if typeof(propertyName) ~= "string" then
			continue
		end

		local IsSuccess, ErrorMessage = pcall(function()
			(instance :: any)[propertyName] = value
		end)

		if not IsSuccess then
			warn(`[{API_MESSAGE_NAME_INSTANCE}] Could not apply '{propertyName}' on {instance:GetFullName()}: {ErrorMessage}\n{CreateDeepTraceback()}`)
		end
	end
end

local function SelectorMatches(instance : Instance, selector : string) : boolean
	local Prefix = selector:sub(1, 1)
	local Suffix = selector:sub(-1)

	if Prefix == "@" then
		return instance.Name == selector:sub(2)
	elseif Prefix == "#" then
		return CollectionService:HasTag(instance, selector:sub(2))
	elseif Prefix == "$" then
		local Word = selector:sub(2)
		return instance.Name:sub(1, #Word) == Word
	elseif Suffix == "$" then
		local Word = selector:sub(1, -2)
		return instance.Name:sub(-#Word) == Word
	else
		return instance.ClassName == selector
	end
end

local function ApplyRules(instance : Instance, rules : {StyleRule}, propertyLog : Log, scope : ScopeLike)
	for _, rule in rules do
		if SelectorMatches(instance, rule.Selector) then
			CapturePropertyLog(instance, rule.Properties, propertyLog)
			ApplyProperties(instance, rule.Properties, scope)
		end
	end
end

local function IsStyleSheetInstance(value : any) : boolean
	return typeof(value) == "table" and value.__SEAM_STYLESHEET_INSTANCE ~= nil
end

local function ApplyStyleSheetInstance(self : StyleSheetInstance, object : Instance)
	self:Apply(object)
end

local function ApplyGroupedStyleSheet(group : StyleSheetGroup, instance : Instance, styleSheetKey : any)
	local StyleSheetObject = group.StyleSheets[styleSheetKey]

	if not StyleSheetObject then
		warn(`[{API_MESSAGE_NAME}] No stylesheet found for key '{styleSheetKey}'\n{CreateDeepTraceback()}`)
		return
	end

	StyleSheetObject:Apply(instance)
end

local function ApplyStyleSheet(_, object : Instance, activeStyleSheet : StyleSheetInstance | StyleSheetGroup | any)
	if IsStyleSheetInstance(activeStyleSheet) then
		activeStyleSheet:Apply(object)
		return
	end

	if typeof(activeStyleSheet) == "table" and activeStyleSheet.__SEAM_STYLESHEET_GROUP then
		warn(`[{API_MESSAGE_NAME}] StyleSheet groups require an explicit key. Use [Seam.StyleSheet.group(...)] = key\n{CreateDeepTraceback()}`)
		return
	end

	if typeof(activeStyleSheet) == "table" and activeStyleSheet.__SEAM_STYLESHEET_INSTANCE == nil and #activeStyleSheet > 0 then
		local InlineStyleSheet = StyleSheet.new()

		for _, rule in activeStyleSheet do
			if typeof(rule) == "table" and typeof(rule.Selector) == "string" and typeof(rule.Properties) == "table" then
				InlineStyleSheet:Style(rule.Selector)(rule.Properties)
			end
		end

		InlineStyleSheet:Apply(object)
		return
	end

	warn(`[{API_MESSAGE_NAME}] [Seam.StyleSheet] expects Seam.StyleSheet.new() or a rule array\n{CreateDeepTraceback()}`)
end

function StyleSheet.new() : StyleSheetInstance
	local Rules : {StyleRule} = {}
	local Logs : {[Instance] : Log} = {}
	local Scopes : {[Instance] : ScopeLike} = {}
	local StyleSheetObject = {}

	StyleSheetObject.__SEAM_STYLESHEET_INSTANCE = "StyleSheetInstance"

	function StyleSheetObject.Style(_ : StyleSheetInstance, selector : string) : (Properties) -> ()
		return function(properties : Properties)
			table.insert(Rules, {
				Selector = selector,
				Properties = properties,
			})
		end
	end

	function StyleSheetObject.Apply(self : StyleSheetInstance, root : Instance)
		local ActiveStyleSheet = ActiveStyleSheets[root]

		if ActiveStyleSheet then
			ActiveStyleSheet:Unapply(root)
		end

		ActiveStyleSheets[root] = self
		Logs[root] = {}

		local ApplyScope = Scope({})
		Scopes[root] = ApplyScope

		ApplyRules(root, Rules, Logs[root], ApplyScope)

		for _, descendant in root:GetDescendants() do
			ApplyRules(descendant, Rules, Logs[root], ApplyScope)
		end

		ApplyScope:AddObject(root.DescendantAdded:Connect(function(descendant : Instance)
			ApplyRules(descendant, Rules, Logs[root], ApplyScope)
		end))

		ApplyScope:AddObject(root.DescendantRemoving:Connect(function(descendant : Instance)
			if Logs[root] then
				Logs[root][descendant] = nil
			end
		end))

		ApplyScope:AddObject(root.Destroying:Connect(function()
			self:Unapply(root)
		end))
	end

	function StyleSheetObject.Unapply(_ : StyleSheetInstance, root : Instance)
		local PropertyLog = Logs[root]

		if not PropertyLog then
			return
		end

		local ApplyScope = Scopes[root]

		Logs[root] = nil
		Scopes[root] = nil
		ActiveStyleSheets[root] = nil

		for instanceObject, properties in PropertyLog do
			for propertyName, value in properties do
				pcall(function()
					(instanceObject :: any)[propertyName] = value
				end)
			end
		end

		if ApplyScope then
			-- Two rules can set the same attribute, so the newest is undone first to get back to the original
			ApplyScope.Bucket:Reverse()
			ApplyScope:Destroy()
		end
	end

	function StyleSheetObject.Destroy(self : StyleSheetInstance)
		for root in Logs do
			self:Unapply(root)
		end

		table.clear(Rules)
	end

	return (setmetatable(StyleSheetObject, {__call = ApplyStyleSheetInstance}) :: any) :: StyleSheetInstance
end

function StyleSheet.group(stylesheets : {[any] : StyleSheetInstance}) : StyleSheetGroup
	return (setmetatable({
		__SEAM_INDEX = "StyleSheetGroup",
		__SEAM_STYLESHEET_GROUP = "StyleSheetGroup",
		StyleSheets = stylesheets,
	}, {__call = ApplyGroupedStyleSheet}) :: any) :: StyleSheetGroup
end

local StyleSheetCallable = setmetatable({
	new = StyleSheet.new,
	group = StyleSheet.group,
}, {__call = ApplyStyleSheet})

return Descriptions.Describe(StyleSheetCallable, {Scoping = "Forbidden", IsPropertyKey = true})
