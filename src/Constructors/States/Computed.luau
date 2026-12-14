-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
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

local function Destroy(self)
	Graph.DestroyNode(self.__SEAM_NODE)

	local BucketInstance = self.__SEAM_BUCKET

	if BucketInstance ~= nil then
		BucketInstance:Destroy()
	end
end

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

	local Previous = Public.__SEAM_VALUE
	local IsFirstRun = not node[InitializedSlot]
	local Result = TrackedRead.Call(node, node[CallbackSlot])

	Graph.PopActive(node)
	Public.__SEAM_VALUE = Result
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

local function Get(public) : any
	local Node = public.__SEAM_NODE

	if Node[DestroyedSlot] or Node[EvaluatingSlot] then
		return public.__SEAM_VALUE
	end

	if not Node[InitializedSlot] or Node[DirtySlot] then
		local Previous = DriveNode

		DriveNode = Node
		Graph.Drive(RunDriven)
		DriveNode = Previous
	end

	return public.__SEAM_VALUE
end

return function(callback : ((value : any) -> any) -> any?)
	local Node = Graph.CreateNode()
	local ActiveComputation = {
		__SEAM_STATE = true,
		__SEAM_NODE = Node,
		__SEAM_OBJECT = COMPUTED_SYMBOL,
		Get = Get,
		Bind = StateManager.Bind,
		Destroy = Destroy,
	}

	Node[CallbackSlot] = callback
	Graph.SetEvaluate(Node, Run)
	Graph.Register(ActiveComputation, Node)

	return ActiveComputation
end
