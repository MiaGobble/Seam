-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local TrackedRead = require(Modules.TrackedRead)

return function(callback : ((value : any) -> any) -> ())
	local Node = Graph.CreateNode()
	local Use, Start, Commit = TrackedRead(Node)

	local function Run()
		if Graph.IsDestroyed(Node) or Graph.IsEvaluating(Node) then
			return
		end

		Graph.PushActive(Node)
		Graph.SetEvaluating(Node, true)
		Graph.SetDirty(Node, false)
		Start()

		callback(Use)

		Graph.PopActive(Node)

		if Graph.IsDestroyed(Node) then
			Graph.SetEvaluating(Node, false)
			return
		end

		Commit()
		Graph.SetEvaluating(Node, false)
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
