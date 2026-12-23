-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)

-- Variables
local EffectTemplate : any -- Set below, because it needs the functions

-- Called by the graph when a source changed.
local function Update(self)
	if self.Status == "Destroyed" or self.Status == "Evaluating" then
		return
	end

	Graph.Evaluate(self)
	Graph.Commit(self)
end

EffectTemplate = Graph.CreateTemplate({
	Destroy = Graph.DestroyNode,
}, Update)

return Descriptions.Describe(function(callback : ((value : any) -> any) -> ()) : {Destroy : (self : any) -> ()}
	local ActiveEffect = table.clone(EffectTemplate)

	ActiveEffect.Callback = callback
	Graph.RunFirst(ActiveEffect)

	return ActiveEffect
end, {Scoping = "Allowed"})
