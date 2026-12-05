-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Utilities = script.Parent.Parent.Utilities
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local Symbol = require(Modules.Symbol)
local IsValueChanged = require(Modules.IsValueChanged)
local IsState = require(Utilities.IsState)

return function(callback : ((value : any) -> any) -> any?)
	local BucketInstance = Bucket.new()
	local AttachedSignal = Signal.new()
	local CurrentValue = nil
	local IsInitialized = false
	local Seen : {[any] : boolean} = {}
	local ActiveComputation : any

	local Node = {
		Rank = 1,
		IsDirty = false,
		IsEvaluating = false,
		IsDestroyed = false,
		Public = nil,
		Sources = {},
		SourceIndex = {},
	}

	local function Run()
		if Node.IsDestroyed or Node.IsEvaluating then
			return
		end

		Graph.PushActive(Node)
		Node.IsEvaluating = true
		Node.IsDirty = false
		table.clear(Seen)

		local function Use(thisValue : any)
			if IsState(thisValue) then
				Seen[thisValue] = true

				if Node.Sources[thisValue] ~= true then
					Graph.Subscribe(thisValue, Node)
				end

				local Pull = thisValue.__SEAM_PULL

				if Pull ~= nil then
					return Pull()
				end

				return thisValue.Value
			end

			return thisValue
		end

		local Previous = CurrentValue
		local IsFirstRun = not IsInitialized
		local Result = callback(Use)

		Graph.PopActive(Node)
		Node.IsEvaluating = false
		CurrentValue = Result
		IsInitialized = true

		if Node.IsDestroyed then
			return
		end

		local Stale = nil

		for source in Node.Sources do
			if not Seen[source] then
				if Stale == nil then
					Stale = {}
				end

				table.insert(Stale, source)
			end
		end

		if Stale ~= nil then
			for _, source in Stale do
				Graph.Unsubscribe(source, Node)
			end
		end

		if IsFirstRun or not IsValueChanged(Previous, CurrentValue) then
			return
		end

		Graph.Notify(ActiveComputation)
	end

	local function Ensure() : any
		if Node.IsDestroyed or Node.IsEvaluating then
			return CurrentValue
		end

		if not IsInitialized or Node.IsDirty then
			Graph.Drive(Run)
		end

		return CurrentValue
	end

	Node.Evaluate = Run

	local ComputationObject = {
		__SEAM_OBJECT = Symbol.new("ComputedInstance"),
	}

	function ComputationObject.Destroy()
		Graph.DestroyNode(Node)
		BucketInstance:Destroy()
	end

	ActiveComputation = setmetatable({
		__SEAM_STATE = true,
		__SEAM_PULL = Ensure,
	}, {
		__index = function(_, index)
			if index == "Value" then
				return Ensure()
			elseif index == "AttachedToInstance" then
				return AttachedSignal
			end

			return ComputationObject[index]
		end,
		__call = function(_, object : Instance, index : string)
			AttachedSignal:Fire(object)

			BucketInstance:Add(StateManager.AttachStateToObject(object, {
				Value = function()
					return Ensure()
				end,

				PropertyName = index,
			}))

			return ActiveComputation
		end,
	})

	Graph.Register(ActiveComputation, Node)

	return ActiveComputation
end
