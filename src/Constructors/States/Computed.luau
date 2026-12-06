-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Bucket = require(Modules.Bucket)
local Signal = require(Modules.Signal)
local Symbol = require(Modules.Symbol)
local IsValueChanged = require(Modules.IsValueChanged)
local TrackedRead = require(Modules.TrackedRead)

local DirtySlot = Graph.DirtySlot
local EvaluatingSlot = Graph.EvaluatingSlot
local DestroyedSlot = Graph.DestroyedSlot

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
			Source = self,
			PropertyName = index,
		}))

		return self
	end,
}

return function(callback : ((value : any) -> any) -> any?)
	local CurrentValue = nil
	local IsInitialized = false
	local ActiveComputation : any
	local Node = Graph.CreateNode()
	local Use, Start, Commit = TrackedRead(Node)

	local function Run()
		if Node[DestroyedSlot] or Node[EvaluatingSlot] then
			return
		end

		Graph.PushActive(Node)
		Node[EvaluatingSlot] = true
		Node[DirtySlot] = false
		Start()

		local Previous = CurrentValue
		local IsFirstRun = not IsInitialized
		local Result = callback(Use)

		Graph.PopActive(Node)
		CurrentValue = Result
		IsInitialized = true

		if Node[DestroyedSlot] then
			Node[EvaluatingSlot] = false
			return
		end

		-- Stay evaluating through Commit. Subscribe can flush, and this run
		-- already read the values it is linking.
		Commit()
		Node[EvaluatingSlot] = false

		if IsFirstRun or not IsValueChanged(Previous, CurrentValue) then
			return
		end

		Graph.Notify(ActiveComputation)
	end

	local function Ensure() : any
		if Node[DestroyedSlot] or Node[EvaluatingSlot] then
			return CurrentValue
		end

		if not IsInitialized or Node[DirtySlot] then
			Graph.Drive(Run)
		end

		return CurrentValue
	end

	Graph.SetEvaluate(Node, Run)

	ActiveComputation = setmetatable({
		__SEAM_STATE = true,
		__SEAM_PULL = Ensure,
		__SEAM_NODE = Node,
		__SEAM_OBJECT = COMPUTED_SYMBOL,
	}, ComputedMetatable)

	Graph.Register(ActiveComputation, Node)

	return ActiveComputation
end
