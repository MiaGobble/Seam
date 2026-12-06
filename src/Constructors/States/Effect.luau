-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local TrackedRead = require(Modules.TrackedRead)

return function(callback : ((value : any) -> any) -> ())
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

		callback(Use)

		Graph.PopActive(Node)
		Node.IsEvaluating = false

		if Node.IsDestroyed then
			return
		end

		Commit()
	end

	Node.Evaluate = Run

	local EffectObject = {
		Destroy = function()
			Graph.DestroyNode(Node)
		end,
	}

	Run()

	return EffectObject
end
