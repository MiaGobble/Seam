-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local IsValueChanged = require(Modules.IsValueChanged)
local Symbol = require(Modules.Symbol)

-- Constants
const VALUE_SYMBOL = Symbol.new("Value")

-- Variables
const ValueMethods = {}

local function CloneTableToPath(root : any, path : {any}?)
	if typeof(root) ~= "table" then
		error("TableInsert, TableRemove, and TableSet can only be used when Value is a table")
	end

	local SafePath = if path ~= nil then path else {}

	if typeof(SafePath) ~= "table" then
		error("Path must be a table of keys")
	end

	local OldRoot = root
	local NewRoot = table.clone(OldRoot)
	local OldCursor = OldRoot
	local NewCursor = NewRoot

	for _, key in SafePath do
		local OldNext = OldCursor[key]

		if typeof(OldNext) ~= "table" then
			error("Path points to a non-table value")
		end

		local NewNext = table.clone(OldNext)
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
	local NewRoot = table.clone(OldRoot)
	local OldCursor = OldRoot
	local NewCursor = NewRoot

	for index = 1, #path - 1 do
		local Key = path[index]
		local OldNext = OldCursor[Key]

		if typeof(OldNext) ~= "table" then
			error("Path points to a non-table value")
		end

		local NewNext = table.clone(OldNext)
		NewCursor[Key] = NewNext
		OldCursor = OldNext
		NewCursor = NewNext
	end

	return NewRoot, OldCursor, NewCursor, path[#path]
end

local function EnsureBucket(self)
	local BucketInstance = self.__SEAM_BUCKET

	if BucketInstance == nil then
		BucketInstance = Bucket.new()
		rawset(self, "__SEAM_BUCKET", BucketInstance)
	end

	return BucketInstance
end

local function EnsureAttached(self)
	local AttachedSignal = self.__SEAM_ATTACHED

	if AttachedSignal == nil then
		AttachedSignal = Signal.new()
		rawset(self, "__SEAM_ATTACHED", AttachedSignal)
	end

	return AttachedSignal
end

function ValueMethods:Destroy()
	local BucketInstance = self.__SEAM_BUCKET

	if BucketInstance ~= nil then
		BucketInstance:Destroy()
	end
end

function ValueMethods:TableInsert(insertedValue : any, path : {any}?)
	local NewRoot, TargetTable = CloneTableToPath(self.__SEAM_VALUE, path)

	table.insert(TargetTable, insertedValue)
	self.Value = NewRoot
end

function ValueMethods:TableRemove(removedValueIndex : number, path : {any}?)
	if typeof(removedValueIndex) ~= "number" then
		error("RemovedValueIndex must be a number")
	end

	local NewRoot, TargetTable = CloneTableToPath(self.__SEAM_VALUE, path)

	table.remove(TargetTable, removedValueIndex)
	self.Value = NewRoot
end

function ValueMethods:TableSet(newTargetValue : any, path : {any}?)
	local SafePath = if path ~= nil then path else {}

	if typeof(SafePath) ~= "table" then
		error("Path must be a table of keys")
	end

	if #SafePath == 0 then
		self.Value = newTargetValue
		return
	end

	local NewRoot, _, NewParent, LastKey = CloneTableToParentPath(self.__SEAM_VALUE, SafePath)
	NewParent[LastKey] = newTargetValue
	self.Value = NewRoot
end

const ValueMetatable = {
	__index = function(self, index)
		if index == "Value" then
			return self.__SEAM_VALUE
		elseif index == "AttachedToInstance" then
			return EnsureAttached(self)
		end

		return ValueMethods[index]
	end,

	__newindex = function(self, index, newValue)
		if index == "Value" then
			if self.__SEAM_LOCKED then
				error("Attempt to modify value when locked.")
			end

			local ValueType = self.__SEAM_TYPE

			if ValueType ~= nil then
				if newValue ~= nil and typeof(newValue) ~= ValueType then
					error(`Invalid value type! Expected {ValueType}, got {typeof(newValue)}`)
				end
			elseif newValue ~= nil then
				rawset(self, "__SEAM_TYPE", typeof(newValue))
			end

			if not IsValueChanged(self.__SEAM_VALUE, newValue) then
				return
			end

			rawset(self, "__SEAM_VALUE", newValue)
			Graph.Notify(self)
			return
		elseif index == "__LOCKED" then
			if newValue == true then
				self.__SEAM_LOCKED = true
				self:Destroy()
				return
			end

			error("Can not unlock values.")
		else
			error("Ran into an unexpected error")
		end
	end,

	__call = function(self, object, index)
		if not object then
			return
		end

		if not index then
			return
		end

		local CurrentValue = self.__SEAM_VALUE

		if typeof(CurrentValue) == "table" and CurrentValue ~= nil then
			object[index] = table.clone(CurrentValue)
		else
			object[index] = CurrentValue
		end

		EnsureAttached(self):Fire(object)

		EnsureBucket(self):Add(StateManager.AttachStateToObject(object, {
			Value = function()
				local StoredValue = self.__SEAM_VALUE

				if typeof(StoredValue) == "table" and StoredValue ~= nil then
					return table.clone(StoredValue)
				end

				return StoredValue
			end,

			Source = self,

			PropertyName = index,
		}))
	end,
}

return function(thisValue : any)
	local ValueType = if thisValue ~= nil then typeof(thisValue) else nil

	if ValueType == "table" then
		-- Seam values clone tables before using them
		thisValue = table.clone(thisValue)
	end

	local ActiveValue = setmetatable({
		__SEAM_STATE = true,
		__SEAM_LOCKED = false,
		__SEAM_OBJECT = VALUE_SYMBOL,
	}, ValueMetatable)

	rawset(ActiveValue, "__SEAM_VALUE", thisValue)

	if ValueType ~= nil then
		rawset(ActiveValue, "__SEAM_TYPE", ValueType)
	end

	return ActiveValue
end
