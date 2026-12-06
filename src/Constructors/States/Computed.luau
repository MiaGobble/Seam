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
local CallbackSlot = Graph.CallbackSlot
local InitializedSlot = Graph.InitializedSlot
local PublicSlot = Graph.PublicSlot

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
			return self.__SEAM_PULL(self)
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

local DriveNode = nil

local function Run(node)
	if node[DestroyedSlot] or node[EvaluatingSlot] then
		return
	end

	local Public = node[PublicSlot]

	Graph.PushActive(node)
	node[EvaluatingSlot] = true
	node[DirtySlot] = false
	TrackedRead.Start(node)

	local Previous = rawget(Public, "__SEAM_VALUE")
	local IsFirstRun = not node[InitializedSlot]
	local Result = TrackedRead.Call(node, node[CallbackSlot])

	Graph.PopActive(node)
	rawset(Public, "__SEAM_VALUE", Result)
	node[InitializedSlot] = true

	if node[DestroyedSlot] then
		node[EvaluatingSlot] = false
		return
	end

	-- Stay evaluating through Commit. Subscribe can flush, and this run
	-- already read the values it is linking.
	TrackedRead.Commit(node)
	node[EvaluatingSlot] = false

	if IsFirstRun or not IsValueChanged(Previous, Result) then
		return
	end

	Graph.Notify(Public)
end

local function RunDriven()
	Run(DriveNode)
end

local function Ensure(public) : any
	local Node = rawget(public, "__SEAM_NODE")

	if Node[DestroyedSlot] or Node[EvaluatingSlot] then
		return rawget(public, "__SEAM_VALUE")
	end

	if not Node[InitializedSlot] or Node[DirtySlot] then
		local Previous = DriveNode

		DriveNode = Node
		Graph.Drive(RunDriven)
		DriveNode = Previous
	end

	return rawget(public, "__SEAM_VALUE")
end

return function(callback : ((value : any) -> any) -> any?)
	local Node = Graph.CreateNode()
	local ActiveComputation = setmetatable({
		__SEAM_STATE = true,
		__SEAM_PULL = Ensure,
		__SEAM_NODE = Node,
		__SEAM_OBJECT = COMPUTED_SYMBOL,
	}, ComputedMetatable)

	Node[CallbackSlot] = callback
	Graph.SetEvaluate(Node, Run)
	Graph.Register(ActiveComputation, Node)

	return ActiveComputation
end
