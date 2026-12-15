local Signal = {}
Signal.__index = Signal

-- Imports
local Connection = require(script.Connection)

-- Types extended
export type Connection = Connection.Connection

export type Signal<T...> = {
	Fire : (self : Signal<T...>, T...) -> (),
	FireDeferred : (self : Signal<T...>, T...) -> (),
	Connect : (self : Signal<T...>, callback : (T...) -> ()) -> Connection,
	Once : (self : Signal<T...>, callback : (T...) -> ()) -> Connection,
	DisconnectAll : (self : Signal<T...>) -> (),
	GetConnections : (self : Signal<T...>) -> {Connection},
	Destroy : (self : Signal<T...>) -> (),
	Wait : (self : Signal<T...>) -> T...,
}

-- Variables
local FreeRunnerThread : thread? = nil

local function AcquireRunnerThreadAndCallEventHandler(callback, ...)
	local AcquiredRunnerThread = FreeRunnerThread

	FreeRunnerThread = nil
	callback(...)
	FreeRunnerThread = AcquiredRunnerThread -- The handler finished running, so this runner thread is free again
end

local function RunEventHandlerInFreeThread(...)
	AcquireRunnerThreadAndCallEventHandler(...)

	while true do
		AcquireRunnerThreadAndCallEventHandler(coroutine.yield())
	end
end

local function ErrorOnInvalidGet(_, key : any)
	error(`Attempt to get Signal::{key} (not a valid member)`, 2)
end

local function ErrorOnInvalidSet(_, key : any)
	error(`Attempt to set Signal::{key} (not a valid member)`, 2)
end

function Signal.new<T...>() : Signal<T...>
	local self = setmetatable({}, Signal) :: any

	self._HandlerListHead = false

	return self
end

function Signal.Wrap<T...>(rbxScriptSignal : RBXScriptSignal) : Signal<T...>
	if typeof(rbxScriptSignal) ~= "RBXScriptSignal" then
		error(`Argument #1 to Signal.Wrap must be a RBXScriptSignal; got {typeof(rbxScriptSignal)}`)
	end

	local ThisSignal = Signal.new() :: any

	ThisSignal._ProxyHandler = rbxScriptSignal:Connect(function(...)
		ThisSignal:Fire(...)
	end)

	return ThisSignal
end

function Signal.Is(object : any) : boolean
	return typeof(object) == "table" and getmetatable(object) == Signal
end

function Signal.Connect<T...>(self : Signal<T...>, callback)
	local SignalObject = self :: any
	local ThisConnection = setmetatable({}, Connection) :: any

	ThisConnection.Connected = true
	ThisConnection._Signal = self
	ThisConnection._Callback = callback
	ThisConnection._Next = SignalObject._HandlerListHead
	SignalObject._HandlerListHead = ThisConnection

	return ThisConnection
end

function Signal.ConnectOnce<T...>(self : Signal<T...>, callback)
	return self:Once(callback)
end

function Signal.Once<T...>(self : Signal<T...>, callback)
	local ThisConnection : Connection
	local IsDone = false

	ThisConnection = self:Connect(function(...)
		if IsDone then
			return
		end

		IsDone = true
		ThisConnection:Disconnect()
		callback(...)
	end)

	return ThisConnection
end

function Signal.GetConnections<T...>(self : Signal<T...>)
	local Items = {}
	local Item = (self :: any)._HandlerListHead

	while Item do
		table.insert(Items, Item)
		Item = Item._Next
	end

	return Items
end

function Signal.DisconnectAll<T...>(self : Signal<T...>)
	local SignalObject = self :: any
	local Item = SignalObject._HandlerListHead

	while Item do
		Item.Connected = false
		Item = Item._Next
	end

	SignalObject._HandlerListHead = false

	local YieldedThreads = rawget(SignalObject, "_YieldedThreads") :: {[thread] : unknown}?

	if not YieldedThreads then
		return
	end

	for thread in YieldedThreads do
		if coroutine.status(thread) == "suspended" then
			warn(debug.traceback(thread, "signal disconnected; yielded thread cancelled", 2))
			task.cancel(thread)
		end
	end

	table.clear(YieldedThreads)
end

function Signal.Fire<T...>(self : Signal<T...>, ...)
	local Item = (self :: any)._HandlerListHead

	while Item do
		if Item.Connected then
			-- The cached thread could have been closed externally, which would break dispatch, so check it before reusing it.
			if not FreeRunnerThread or coroutine.status(FreeRunnerThread :: thread) ~= "suspended" then
				FreeRunnerThread = coroutine.create(RunEventHandlerInFreeThread)
			end

			task.spawn(FreeRunnerThread :: thread, Item._Callback, ...)
		end

		Item = Item._Next
	end
end

function Signal.FireDeferred<T...>(self : Signal<T...>, ...)
	local Item = (self :: any)._HandlerListHead

	while Item do
		local ThisConnection = Item

		task.defer(function(...)
			if ThisConnection.Connected then
				ThisConnection._Callback(...)
			end
		end, ...)

		Item = Item._Next
	end
end

function Signal.Wait<T...>(self : Signal<T...>)
	local YieldedThreads : {[thread] : unknown} = rawget(self :: any, "_YieldedThreads") or {}
	local Thread = coroutine.running()

	rawset(self :: any, "_YieldedThreads", YieldedThreads)
	YieldedThreads[Thread] = true

	self:Once(function(...)
		YieldedThreads[Thread] = nil

		if coroutine.status(Thread) == "suspended" then
			task.spawn(Thread, ...)
		end
	end)

	return coroutine.yield()
end

function Signal.Destroy<T...>(self : Signal<T...>)
	self:DisconnectAll()

	local ProxyHandler = rawget(self :: any, "_ProxyHandler")

	if ProxyHandler then
		ProxyHandler:Disconnect()
	end
end

setmetatable(Signal, {
	__index = ErrorOnInvalidGet,
	__newindex = ErrorOnInvalidSet,
})

return Signal
