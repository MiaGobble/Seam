-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)

-- Called by the graph when a source changed.
local function Update(self)
	if self.IsDestroyed or self.IsEvaluating then
		return
	end

	Graph.Evaluate(self)
	Graph.Commit(self)
end

return function(callback : ((value : any) -> any) -> ())
	local ActiveEffect = Graph.InitNode({
		Destroy = Graph.DestroyNode,
	}, Update, callback, false)

	Update(ActiveEffect)

	return ActiveEffect
end
