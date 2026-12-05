-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local Symbol = require(Modules.Symbol)
local IsValueChanged = require(Modules.IsValueChanged)
local TrackedRead = require(Modules.TrackedRead)

-- Constants
const COMPUTED_SYMBOL = Symbol.new("ComputedInstance")

-- Variables
const ComputedMethods = {}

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

function ComputedMethods:Destroy()
	Graph.DestroyNode(self.__SEAM_NODE)

	local BucketInstance = self.__SEAM_BUCKET

	if BucketInstance ~= nil then
		BucketInstance:Destroy()
	end
end

const ComputedMetatable = {
	__index = function(self, index)
		if index == "Value" then
			return self.__SEAM_PULL()
		elseif index == "AttachedToInstance" then
			return EnsureAttached(self)
		end

		return ComputedMethods[index]
	end,

	__call = function(self, object : Instance, index : string)
		EnsureAttached(self):Fire(object)

		EnsureBucket(self):Add(StateManager.AttachStateToObject(object, {
			Value = self.__SEAM_PULL,
			PropertyName = index,
		}))

		return self
	end,
}

return function(callback : ((value : any) -> any) -> any?)
	local CurrentValue = nil
	local IsInitialized = false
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

	local Use, Start, Commit = TrackedRead(Node)

	local function Run()
		if Node.IsDestroyed or Node.IsEvaluating then
			return
		end

		Graph.PushActive(Node)
		Node.IsEvaluating = true
		Node.IsDirty = false
		Start()

		local Previous = CurrentValue
		local IsFirstRun = not IsInitialized
		local IsSuccess, Result = pcall(callback, Use)

		Graph.PopActive(Node)
		Node.IsEvaluating = false

		if not IsSuccess then
			error(Result, 0)
		end

		CurrentValue = Result
		IsInitialized = true

		if Node.IsDestroyed then
			return
		end

		Commit()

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

	ActiveComputation = setmetatable({
		__SEAM_STATE = true,
		__SEAM_PULL = Ensure,
		__SEAM_NODE = Node,
		__SEAM_OBJECT = COMPUTED_SYMBOL,
	}, ComputedMetatable)

	Graph.Register(ActiveComputation, Node)

	return ActiveComputation
end
