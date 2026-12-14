-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Symbol = require(Modules.Symbol)
local IsValueChanged = require(Modules.IsValueChanged)

-- Constants
const COMPUTED_SYMBOL = Symbol.new("ComputedInstance")

-- Called by the graph when a source changed, or by Get when the value is stale.
local function Update(self)
	if self.Status == "Destroyed" or self.Status == "Evaluating" then
		return
	end

	local Previous = self.__SEAM_VALUE
	local IsFirstRun = not self.IsInitialized
	local Result = Graph.Evaluate(self)

	-- Stored before Commit, because linking can flush a reader that reads this value.
	self.__SEAM_VALUE = Result
	self.IsInitialized = true
	Graph.Commit(self)

	if self.Status == "Destroyed" or IsFirstRun or not IsValueChanged(Previous, Result) then
		return
	end

	Graph.Notify(self)
end

local function Get(self) : any
	local Status = self.Status

	-- Never run, or a source changed while nothing was listening.
	if Status == "Dirty" or (Status == "Clean" and not self.IsInitialized) then
		Graph.Pull(self)
	end

	return self.__SEAM_VALUE
end

local function Destroy(self)
	Graph.DestroyNode(self)

	local BucketInstance = self.__SEAM_BUCKET

	if BucketInstance ~= nil then
		BucketInstance:Destroy()
	end
end

const COMPUTED_TEMPLATE = Graph.CreateTemplate({
	__SEAM_STATE = true,
	__SEAM_OBJECT = COMPUTED_SYMBOL,
	IsInitialized = false,
	Get = Get,
	Bind = StateManager.Bind,
	Destroy = Destroy,
}, Update)

return function(callback : ((value : any) -> any) -> any?)
	local ActiveComputation = table.clone(COMPUTED_TEMPLATE)

	ActiveComputation.Callback = callback

	return ActiveComputation
end
