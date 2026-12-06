-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local TrackedRead = require(Modules.TrackedRead)

local DirtySlot = Graph.DirtySlot
local EvaluatingSlot = Graph.EvaluatingSlot
local DestroyedSlot = Graph.DestroyedSlot

return function(callback : ((value : any) -> any) -> ())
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

		callback(Use)

		Graph.PopActive(Node)

		if Node[DestroyedSlot] then
			Node[EvaluatingSlot] = false
			return
		end

		Commit()
		Node[EvaluatingSlot] = false
	end

	Graph.SetEvaluate(Node, Run)

	local EffectObject = {
		Destroy = function()
			Graph.DestroyNode(Node)
		end,
	}

	Run()

	return EffectObject
end
