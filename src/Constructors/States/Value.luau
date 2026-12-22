-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local IsValueChanged = require(Modules.IsValueChanged)
local Configuration = require(Modules.Configuration)

-- A copy to change, or the table itself when CloneTableValues is off
local function GetWritableTable(original : {[any] : any}) : {[any] : any}
	if Configuration.Get("CloneTableValues") then
		return table.clone(original)
	end

	return original
end

local function AssertNotLocked(self)
	if self.__SEAM_LOCKED then
		error("Attempt to modify value when locked.")
	end
end

local function CloneTableToPath(root : any, path : {any}?)
	if typeof(root) ~= "table" then
		error("TableInsert, TableRemove, and TableSet can only be used when Value is a table")
	end

	local SafePath = if path ~= nil then path else {}

	if typeof(SafePath) ~= "table" then
		error("Path must be a table of keys")
	end

	local OldRoot = root
	local NewRoot = GetWritableTable(OldRoot)
	local OldCursor = OldRoot
	local NewCursor = NewRoot

	for _, key in SafePath do
		local OldNext = OldCursor[key]

		if typeof(OldNext) ~= "table" then
			error("Path points to a non-table value")
		end

		local NewNext = GetWritableTable(OldNext)
		NewCursor[key] = NewNext
		OldCursor = OldNext
		NewCursor = NewNext
	end

	return NewRoot, NewCursor
end

local function CloneTableToParentPath(root : any, path : {any})
	if typeof(root) ~= "table" then
		error("TableSet with a path can only be used when Value is a table")
	end

	if #path == 0 then
		error("Path must contain at least one key")
	end

	local OldRoot = root
	local NewRoot = GetWritableTable(OldRoot)
	local OldCursor = OldRoot
	local NewCursor = NewRoot

	for index = 1, #path - 1 do
		local Key = path[index]
		local OldNext = OldCursor[Key]

		if typeof(OldNext) ~= "table" then
			error("Path points to a non-table value")
		end

		local NewNext = GetWritableTable(OldNext)
		NewCursor[Key] = NewNext
		OldCursor = OldNext
		NewCursor = NewNext
	end

	return NewRoot, OldCursor, NewCursor, path[#path]
end

local function Get(self)
	return self.__SEAM_VALUE
end

local function Set(self, newValue : any)
	AssertNotLocked(self)

	local ValueType = self.__SEAM_TYPE

	if Configuration.Get("IgnoreValueType") then
		-- Still tracked, so turning the setting off locks to the current type
		if newValue ~= nil then
			self.__SEAM_TYPE = typeof(newValue)
		end
	elseif ValueType ~= nil then
		if newValue ~= nil and typeof(newValue) ~= ValueType then
			error(`Invalid value type! Expected {ValueType}, got {typeof(newValue)}`)
		end
	elseif newValue ~= nil then
		self.__SEAM_TYPE = typeof(newValue)
	end

	if not IsValueChanged(self.__SEAM_VALUE, newValue) then
		return
	end

	self.__SEAM_VALUE = newValue
	Graph.Notify(self)
end

local function Destroy(self)
	local BucketInstance = self.__SEAM_BUCKET

	if BucketInstance ~= nil then
		self.__SEAM_BUCKET = nil -- A destroyed bucket takes nothing new, so a later Bind makes its own
		BucketInstance:Destroy()
	end
end

local function Lock(self)
	self.__SEAM_LOCKED = true
	Destroy(self)
end

-- An edited table that is still the same object would look unchanged to Set, so it notifies directly
local function CommitTable(self, newRoot : {[any] : any})
	if newRoot ~= self.__SEAM_VALUE then
		self:Set(newRoot)
		return
	end

	Graph.Notify(self)
end

local function TableInsert(self, insertedValue : any, path : {any}?)
	AssertNotLocked(self)

	local NewRoot, TargetTable = CloneTableToPath(self.__SEAM_VALUE, path)

	table.insert(TargetTable, insertedValue)
	CommitTable(self, NewRoot)
end

local function TableRemove(self, removedValueIndex : number, path : {any}?)
	if typeof(removedValueIndex) ~= "number" then
		error("RemovedValueIndex must be a number")
	end

	AssertNotLocked(self)

	local NewRoot, TargetTable = CloneTableToPath(self.__SEAM_VALUE, path)

	table.remove(TargetTable, removedValueIndex)
	CommitTable(self, NewRoot)
end

local function TableSet(self, newTargetValue : any, path : {any}?)
	local SafePath = if path ~= nil then path else {}

	if typeof(SafePath) ~= "table" then
		error("Path must be a table of keys")
	end

	if #SafePath == 0 then
		self:Set(newTargetValue)
		return
	end

	AssertNotLocked(self)

	local NewRoot, _, NewParent, LastKey = CloneTableToParentPath(self.__SEAM_VALUE, SafePath)
	NewParent[LastKey] = newTargetValue
	CommitTable(self, NewRoot)
end

return Descriptions.Describe(function(thisValue : any)
	local ValueType = if thisValue ~= nil then typeof(thisValue) else nil

	if ValueType == "table" and Configuration.Get("CloneTableValues") then
		-- Seam values clone tables before using them
		thisValue = table.clone(thisValue)
	end

	return {
		__SEAM_STATE = true,
		__SEAM_LOCKED = false,
		__SEAM_OBJECT = "Value",
		__SEAM_VALUE = thisValue,
		__SEAM_TYPE = ValueType,
		Get = Get,
		Set = Set,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
		Lock = Lock,
		TableInsert = TableInsert,
		TableRemove = TableRemove,
		TableSet = TableSet,
	}
end, {Scoping = "Allowed"})
