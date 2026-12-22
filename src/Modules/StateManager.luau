local StateManager = {}

-- Types
type StateInstance = {
	Value : () -> any?,
	PropertyName : string,
	Source : any?,
}

type AttachedConnection = {
	Connected : boolean,
	Callback : (attachedInstance : Instance) -> (),
	Connections : {AttachedConnection},
	Disconnect : (self : AttachedConnection) -> (),
}

-- Imports
local Bucket = require(script.Parent.Bucket)
local Graph = require(script.Parent.Graph)
local IsValueChanged = require(script.Parent.IsValueChanged)
local UpdateSignals = require(script.Parent.UpdateSignals)
local CreateDeepTraceback = require(script.Parent.CreateDeepTraceback)

-- Variables
-- One live binding per source, object, and property. A second attach replaces it.
-- The values are weak too, because a binding points back at its source and would keep it alive. The source's bucket holds them.
local BindingsBySource = setmetatable({}, {__mode = "kv"})
local BindingsByInstance : {[Instance] : {[any] : boolean}} = setmetatable({}, {__mode = "k"}) :: any -- One Destroying connection per instance, shared by its bindings

-- The source's bindings, by object and then property. Destroying the source destroys them.
local function GetSourceBindings(source : any) : {[any] : {[string] : any}}
	local ExistingBindings = BindingsBySource[source]

	if ExistingBindings ~= nil then
		return ExistingBindings
	end

	local SourceBindings = {}
	local SourceBucket = source.__SEAM_BUCKET

	if SourceBucket == nil then
		SourceBucket = Bucket.new()
		source.__SEAM_BUCKET = SourceBucket
	end

	SourceBucket:Add(function()
		BindingsBySource[source] = nil

		for _, propertyBindings in SourceBindings do
			for _, binding in propertyBindings do
				binding:Destroy()
			end
		end
	end)

	BindingsBySource[source] = SourceBindings

	return SourceBindings
end

local function RememberBinding(source : any, object : any, propertyName : string, bucket : any)
	local SourceBindings = GetSourceBindings(source)
	local PropertyBindings = SourceBindings[object]

	if PropertyBindings == nil then
		PropertyBindings = {}
		SourceBindings[object] = PropertyBindings
	end

	local Previous = PropertyBindings[propertyName]

	-- Replaced first, so the previous binding does not clear the entry as it goes
	PropertyBindings[propertyName] = bucket

	if Previous ~= nil then
		Previous:Destroy()
	end

	function bucket.Destroy(self)
		if PropertyBindings[propertyName] == self then
			PropertyBindings[propertyName] = nil
		end

		if next(PropertyBindings) == nil then
			SourceBindings[object] = nil
		end

		Bucket.Destroy(self)
	end
end

local function TrackInstanceBinding(object : Instance, bucket : any)
	local Bindings = BindingsByInstance[object]

	if Bindings == nil then
		-- Weak, so a binding destroyed earlier drops out without a cleanup of its own.
		local NewBindings = setmetatable({}, {__mode = "k"})
		Bindings = NewBindings
		BindingsByInstance[object] = NewBindings

		-- Does not mention the instance, because the connection would then keep it alive
		object.Destroying:Once(function()
			for binding in NewBindings do
				binding:Destroy()
			end
		end)
	end

	Bindings[bucket] = true
end

local function DisconnectAttached(connection : AttachedConnection)
	if not connection.Connected then
		return
	end

	connection.Connected = false
	table.remove(connection.Connections, table.find(connection.Connections, connection))
end

local function GetObjectType(object : any) : string
	if typeof(object) == "Instance" then
		return "Instance"
	elseif typeof(object) == "table" and object.__SEAM_OBJECT then
		return "SeamObject"
	end

	return "Unknown"
end

local function ReadStateValue(stateInstance : StateInstance) : any
	local NewValue = stateInstance.Value

	if typeof(NewValue) ~= "function" then
		return NewValue
	end

	local Source = stateInstance.Source

	return if Source ~= nil then NewValue(Source) else NewValue()
end

-- Propagates the state's value to an instance property
local function CreateInstanceUpdater(object : Instance, stateInstance : StateInstance) : () -> ()
	local LastValue = nil

	return function()
		local NewValue = ReadStateValue(stateInstance)

		if LastValue ~= nil and not IsValueChanged(LastValue, NewValue) then
			return
		end

		-- Reading the property crosses into the engine, so the type is only checked when it differs from the last write.
		if LastValue == nil or typeof(LastValue) ~= typeof(NewValue) then
			local CurrentType = typeof((object :: any)[stateInstance.PropertyName])

			if CurrentType ~= typeof(NewValue) then
				warn(`{object:GetFullName()} expected type {CurrentType} for attached state value, got a value of type {typeof(NewValue)}{"\n"}{CreateDeepTraceback()}`)
				return
			end
		end

		(object :: any)[stateInstance.PropertyName] = NewValue
		LastValue = NewValue
	end
end

-- Propagates the state's value to a Seam state through its setter, such as SetTarget for "Target"
local function CreateSeamObjectUpdater(object : any, stateInstance : StateInstance) : () -> ()
	local SetterName = `Set{stateInstance.PropertyName}`
	local LastValue = nil

	return function()
		local NewValue = ReadStateValue(stateInstance)

		if LastValue ~= nil and not IsValueChanged(LastValue, NewValue) then
			return
		end

		object[SetterName](object, NewValue)
		LastValue = NewValue
	end
end

function StateManager.AttachStateToObject(object : any, stateInstance : StateInstance)
	local ObjectType = GetObjectType(object)
	local BucketInstance = Bucket.new()
	local UpdateFunction : () -> ()

	if ObjectType == "Instance" then
		UpdateFunction = CreateInstanceUpdater(object, stateInstance)
		TrackInstanceBinding(object, BucketInstance)
	elseif ObjectType == "SeamObject" then
		UpdateFunction = CreateSeamObjectUpdater(object, stateInstance)
	else
		error(`Attempted to attach non-state to object:\n{CreateDeepTraceback()}`)
	end

	if stateInstance.Source ~= nil then
		RememberBinding(stateInstance.Source, object, stateInstance.PropertyName, BucketInstance)
		BucketInstance:Add(Graph.Listen(stateInstance.Source, UpdateFunction))
	else
		BucketInstance:Add(UpdateSignals.OnFrameUpdate:Connect(UpdateFunction))
	end

	-- Applied in place rather than in a new thread; a failure is still reported without stopping the caller.
	local IsSuccess, ErrorMessage = pcall(UpdateFunction)

	if not IsSuccess then
		warn(ErrorMessage)
	end

	return BucketInstance
end

-- Shared by every state as its Bind method.
function StateManager.Bind(state : any, object : any, propertyName : string)
	local AttachedConnections = state.__SEAM_ATTACHED_CONNECTIONS

	if AttachedConnections ~= nil then
		-- Cloned, so a callback that disconnects does not shift the list mid-loop
		for _, connection in table.clone(AttachedConnections) do
			if connection.Connected then
				task.spawn(connection.Callback, object)
			end
		end
	end

	StateManager.AttachStateToObject(object, {
		Value = state.Get,
		Source = state,
		PropertyName = propertyName,
	})

	return state
end

-- Shared by every state as its OnAttached method. Runs the callback each time Bind attaches the state to an object.
function StateManager.OnAttached(state : any, callback : (attachedInstance : Instance) -> ())
	local AttachedConnections = state.__SEAM_ATTACHED_CONNECTIONS

	-- Created on first use, so a state nobody watches does not carry a list.
	if AttachedConnections == nil then
		AttachedConnections = {}
		state.__SEAM_ATTACHED_CONNECTIONS = AttachedConnections
	end

	local Connection : AttachedConnection = {
		Connected = true,
		Callback = callback,
		Connections = AttachedConnections,
		Disconnect = DisconnectAttached,
	}

	table.insert(AttachedConnections, Connection)

	return Connection
end

return StateManager
