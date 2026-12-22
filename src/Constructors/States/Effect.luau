-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)

-- Called by the graph when a source changed.
local function Update(self)
	if self.Status == "Destroyed" or self.Status == "Evaluating" then
		return
	end

	Graph.Evaluate(self)
	Graph.Commit(self)
end

const EFFECT_TEMPLATE = Graph.CreateTemplate({
	Destroy = Graph.DestroyNode,
}, Update)

return Descriptions.Describe(function(callback : ((value : any) -> any) -> ())
	local ActiveEffect = table.clone(EFFECT_TEMPLATE)

	ActiveEffect.Callback = callback
	Graph.RunFirst(ActiveEffect)

	return ActiveEffect
end, {Scoping = "Allowed"})
