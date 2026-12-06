-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local TrackedRead = require(Modules.TrackedRead)

local DirtySlot = Graph.DirtySlot
local EvaluatingSlot = Graph.EvaluatingSlot
local DestroyedSlot = Graph.DestroyedSlot
local CallbackSlot = Graph.CallbackSlot

local EffectMetatable = {
	__index = {
		Destroy = function(self)
			Graph.DestroyNode(self.__SEAM_NODE)
		end,
	},
}

local function Run(node)
	if node[DestroyedSlot] or node[EvaluatingSlot] then
		return
	end

	Graph.PushActive(node)
	node[EvaluatingSlot] = true
	node[DirtySlot] = false
	TrackedRead.Start(node)

	TrackedRead.Call(node, node[CallbackSlot])

	Graph.PopActive(node)

	if node[DestroyedSlot] then
		node[EvaluatingSlot] = false
		return
	end

	TrackedRead.Commit(node)
	node[EvaluatingSlot] = false
end

return function(callback : ((value : any) -> any) -> ())
	local Node = Graph.CreateNode()

	Node[CallbackSlot] = callback
	Graph.SetEvaluate(Node, Run)
	Run(Node)

	return setmetatable({
		__SEAM_NODE = Node,
	}, EffectMetatable)
end