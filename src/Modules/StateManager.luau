local StateManager = {}

-- Types
type StateInstance = {
	Value : () -> any?,
	PropertyName : string,
	Source : any?,
}

-- Imports
local Bucket = require(script.Parent.Bucket)
local Graph = require(script.Parent.Graph)
local IsValueChanged = require(script.Parent.IsValueChanged)
local UpdateSignals = require(script.Parent.UpdateSignals)
local CreateDeepTraceback = require(script.Parent.CreateDeepTraceback)

-- One live binding per source, object, and property. A second attach replaces it.
local BindingsBySource = setmetatable({}, { __mode = "k" })

local function RememberBinding(source : any, object : any, propertyName : string, bucket : any)
	local SourceBindings = BindingsBySource[source]

	if SourceBindings == nil then
		SourceBindings = setmetatable({}, { __mode = "k" })
		BindingsBySource[source] = SourceBindings
	end

	local PropertyBindings = SourceBindings[object]

	if PropertyBindings == nil then
		PropertyBindings = {}
		SourceBindings[object] = PropertyBindings
	end

	local Previous = PropertyBindings[propertyName]

	if Previous ~= nil then
		PropertyBindings[propertyName] = nil
		Previous:Destroy()
	end

	PropertyBindings[propertyName] = bucket

	function bucket.Destroy(self)
		if PropertyBindings[propertyName] == self then
			PropertyBindings[propertyName] = nil
		end

		Bucket.Destroy(self)
	end
end

local function GetObjectType(object : any) : string
	if typeof(object) == "Instance" then
		return "Instance"
	elseif typeof(object) == "table" then
		if object.__SEAM_OBJECT then
			return "SeamObject"
		end
	end

	return "unknown"
end

-- This function is a bit weird but it's a lot of stuff to essentially just progate changes from one thing to another
function StateManager.AttachStateToObject(object : any, stateInstance : StateInstance)
	local ObjectType = GetObjectType(object)
	local BucketInstance = Bucket.new()
	local UpdateFunction = nil

	if ObjectType == "Instance" then
		-- Propogate state value to a instance

		local LastValue = nil

		UpdateFunction = function()
			local NewValue = stateInstance.Value

			if typeof(NewValue) == "function" then
				local Source = stateInstance.Source

				NewValue = if Source ~= nil then NewValue(Source) else NewValue()
			end

			if LastValue ~= nil and not IsValueChanged(LastValue, NewValue) then
				return
			end

			if typeof(object[stateInstance.PropertyName]) ~= typeof(NewValue) then
				warn(`{object:GetFullName()} expected type {typeof(object[stateInstance.PropertyName])} for attached state value, got a value of type {typeof(NewValue)}{"\n"}{CreateDeepTraceback()}`)
				return
			end

			object[stateInstance.PropertyName] = NewValue
			LastValue = NewValue
		end

		task.defer(function()
			if BucketInstance.CleanupQueue == nil or BucketInstance.IsCleaning then
				return
			end

			BucketInstance:Add(object.AncestryChanged:Connect(function()
				if not object:IsDescendantOf(game) then
					BucketInstance:Destroy()
				end
			end))
		end)
	elseif ObjectType == "SeamObject" then
		-- Propogate state value to a Seam state

		local LastValue = nil

		UpdateFunction = function()
			local NewValue = stateInstance.Value

			if typeof(NewValue) == "function" then
				local Source = stateInstance.Source

				NewValue = if Source ~= nil then NewValue(Source) else NewValue()
			end

			if LastValue ~= nil and not IsValueChanged(LastValue, NewValue) then
				return
			end

			object[stateInstance.PropertyName] = NewValue
			LastValue = NewValue
		end
	else
		error(`Attempted to attach non-state to object:\n{CreateDeepTraceback()}`)
	end

	if stateInstance.Source ~= nil then
		RememberBinding(stateInstance.Source, object, stateInstance.PropertyName, BucketInstance)
		BucketInstance:Add(Graph.Listen(stateInstance.Source, UpdateFunction))
	else
		BucketInstance:Add(UpdateSignals.OnFrameUpdate:Connect(UpdateFunction))
	end

	-- Immediately apply current state to object
	task.spawn(UpdateFunction)

	return BucketInstance
end

return StateManager
