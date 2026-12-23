--[[
	CleanupQueue is a flat array of (object, cleanupCallback) pairs:
	queue[1] is the first object, queue[2] its callback, queue[3] the
	second object, and so on. Objects are cleaned in the order they were added.
]]

local Bucket = {}
Bucket.__index = Bucket

-- Types
export type Bucket = typeof(setmetatable({} :: {
	CleanupQueue : {any},
	IsCleaning : boolean,
}, Bucket))

-- Constants
const TABLE_CLEANUP_METHODS = {
	"Destroy",
	"Disconnect",
	"Cleanup",
	"Clean",
	"Cancel",
}

-- Imports
local CreateDeepTraceback = require(script.Parent.CreateDeepTraceback)

local function DestroyInstance(instance : Instance)
	instance:Destroy()
end

local function DisconnectConnection(connection : RBXScriptConnection)
	connection:Disconnect()
end

-- Shared callbacks, so adding an instance does not read its Destroy method through the engine.
const ENGINE_CLEANUP_CALLBACKS = {
	Instance = DestroyInstance,
	RBXScriptConnection = DisconnectConnection,
}

local function GetMatchingCleanupCallback(object : any, cleanupMethodName : string?) : ((() -> (nil)) | ((any) -> (nil)))
	local ThisType = typeof(object)

	if ThisType == "function" then
		return object
	elseif ThisType == "thread" then
		return function()
			task.cancel(object)
			return nil
		end
	end

	local EngineCleanup = ENGINE_CLEANUP_CALLBACKS[ThisType]

	if EngineCleanup then
		return EngineCleanup :: (any) -> nil
	end

	if ThisType == "table" then
		if cleanupMethodName then
			local NamedCleanup = object[cleanupMethodName]

			if typeof(NamedCleanup) ~= "function" then
				error(`No cleanup method '{cleanupMethodName}' found for object: {object}`)
			end

			return NamedCleanup :: (any) -> nil
		end

		for _, genericCleanupName in TABLE_CLEANUP_METHODS do
			if typeof(object[genericCleanupName]) == "function" then
				return object[genericCleanupName] :: (any) -> nil
			end

			if typeof(object[genericCleanupName:lower()]) == "function" then
				return object[genericCleanupName:lower()] :: (any) -> nil
			end
		end
	end

	error(`No cleanup function found for object: {object}`)
end

local function AssertPromiseValidity(object : any)
	if typeof(object) ~= "table"
		or typeof(object.getStatus) ~= "function"
		or typeof(object.finally) ~= "function"
		or typeof(object.cancel) ~= "function"
	then
		error(`Expected object ({object}) to be a promise`)
	end
end

function Bucket.new() : Bucket
	local self = setmetatable({}, Bucket) :: Bucket

	self.CleanupQueue = {}
	self.IsCleaning = false

	return self
end

function Bucket.Add(self : Bucket, object : any, cleanupMethodName : string?) : any
	if self.IsCleaning then
		error("Cannot add an object to bucket during cleanup")
	end

	-- Resolve first: it throws for objects with no cleanup, and a half-written pair would misalign the queue.
	local CleanupCallback = GetMatchingCleanupCallback(object, cleanupMethodName)
	local Queue = self.CleanupQueue
	local PairIndex = #Queue + 1

	Queue[PairIndex] = object
	Queue[PairIndex + 1] = CleanupCallback

	return object
end

function Bucket.AddPromise(self : Bucket, object : any) : any
	if self.IsCleaning then
		error("Cannot add a promise to bucket during cleanup")
	end

	AssertPromiseValidity(object)

	if object:getStatus() == "Started" then
		object:finally(function()
			if self.IsCleaning then
				return
			end

			self:Remove(object)
		end)

		self:Add(object)
	end

	return object
end

function Bucket.AttachToInstance(self : Bucket, object : Instance) : RBXScriptConnection
	if self.IsCleaning then
		error("Can't attach to instance when cleaning")
	elseif not object:IsDescendantOf(game) then
		error("Can't attach to already destroyed instance")
	end

	local Connection = object.Destroying:Once(function()
		self:Destroy()
	end)

	self:Add(Connection)

	return Connection
end

function Bucket.Extend(self : Bucket) : Bucket
	if self.IsCleaning then
		error("Can't extend bucket when cleaning")
	end

	local SubBucket = Bucket.new()

	self:Add(SubBucket)

	return SubBucket
end

function Bucket.Remove(self : Bucket, object : any)
	if self.IsCleaning then
		error("Can't remove object when cleaning")
	end

	local Queue = self.CleanupQueue

	for index = 1, #Queue, 2 do
		if Queue[index] == object then
			-- Swap-remove: the last pair fills the gap.
			local LastIndex = #Queue - 1

			Queue[index] = Queue[LastIndex]
			Queue[index + 1] = Queue[LastIndex + 1]
			Queue[LastIndex + 1] = nil
			Queue[LastIndex] = nil

			return
		end
	end
end

-- Makes Destroy clean the newest object first, for cleanups that undo each other in layers
function Bucket.Reverse(self : Bucket)
	if self.IsCleaning then
		error("Can't reverse bucket when cleaning")
	end

	local Queue = self.CleanupQueue
	local ReversedQueue = {}

	for index = #Queue - 1, 1, -2 do
		table.insert(ReversedQueue, Queue[index])
		table.insert(ReversedQueue, Queue[index + 1])
	end

	self.CleanupQueue = ReversedQueue
end

function Bucket.GetWrappedDestroy(self : Bucket) : () -> ()
	return function()
		self:Destroy()
	end
end

function Bucket.Destroy(self : Bucket)
	if not self.CleanupQueue or self.IsCleaning then
		return
	end

	local Queue = self.CleanupQueue

	self.IsCleaning = true

	task.spawn(function()
		for index = 1, #Queue, 2 do
			local Object = Queue[index]
			local CleanupCallback : (any) -> nil = Queue[index + 1]

			-- Engine cleanups never yield, so they run in place instead of costing a thread each.
			if CleanupCallback == DestroyInstance or CleanupCallback == DisconnectConnection then
				local IsSuccess, ErrorMessage = pcall(CleanupCallback, Object)

				if not IsSuccess then
					warn(`{ErrorMessage}\n{CreateDeepTraceback()}`)
				end
			else
				CleanupCallback(Object)
			end
		end

		table.clear(Queue)
	end)

	table.clear(self :: any)
end

return Bucket
