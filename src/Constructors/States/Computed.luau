-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local Types = require(Modules.Types)

-- Variables
local Hold = Graph.Hold
local ComputedTemplate : any -- Set below, because it needs the functions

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

	if self.Status == "Destroyed" or IsFirstRun or Previous == Result then
		return
	end

	Graph.Notify(self)
end

local function Get(self) : any
	if self.Status == "Clean" and self.IsInitialized then
		-- Nearly every read ends here. At rank 1 every source is a plain one, and a write to those marks this right away.
		if not Hold.IsActive or self.Rank == 1 then
			return self.__SEAM_VALUE
		end

		Graph.Refresh(self)
	end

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

ComputedTemplate = Graph.CreateTemplate({
	__SEAM_STATE = true,
	__SEAM_OBJECT = "ComputedInstance",
	IsInitialized = false,
	Get = Get,
	Bind = StateManager.Bind,
	OnAttached = StateManager.OnAttached,
	Destroy = Destroy,
}, Update)

return Descriptions.Describe(function(callback : ((value : any) -> any) -> any?) : Types.ComputedInstance<any>
	local ActiveComputation = table.clone(ComputedTemplate)

	ActiveComputation.Callback = callback

	return ActiveComputation
end, {Scoping = "Allowed"})
