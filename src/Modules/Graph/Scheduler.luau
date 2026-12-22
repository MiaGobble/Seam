--[[
	Step 1 and 2 of an update: a write marks its readers dirty, and the
	flush runs them.

	Notify(source) marks every reader of that source dirty. A dirty node is
	put in the bucket for its rank. Flush walks the buckets from the lowest
	rank up, so a node always runs after every source it reads, and each
	node runs at most once per pass.

	A node that can be read (it has Get, like a computed) and has no readers
	is marked dirty but not queued. It recomputes when something reads it.

	Flush waits while a Notify, a Flush, or a Batch is still open. The
	outermost one asks for a flush. It runs right away, or with DeferUpdates
	on, once the current code finishes. An immediate node never waits for that.

	A node that throws is reported and skipped. The rest of the queue still
	runs, and the node runs again after its next change.
]]

local Scheduler = {}

-- Types
type Node = any

-- Imports
local Batch = require(script.Parent.Parent.Batch)
local Configuration = require(script.Parent.Parent.Configuration)

-- IsActive is true while a batch or DeferUpdates holds updates back, so a clean computed can still hold an old value.
-- It is a table so that a read, which checks it every time, does not pay for a function call.
Scheduler.Hold = {IsActive = false}

-- Variables
local Hold = Scheduler.Hold
local Buckets : {[number] : {Node}} = {} -- Queued nodes, by rank
local BucketSizes : {[number] : number} = {}
local LowestRank = math.huge -- math.huge means nothing is queued
local HighestRank = 0
local OpenNotifyCount = 0
local IsFlushing = false
local IsFlushDeferred = false -- A deferred flush is already on its way
local WriteCount = 0 -- Goes up with every write to a plain source, so Pull knows when a computed was last checked
local PassRank = 0 -- Where the running pass is, so Flush can continue it after an error
local PassEndRank = 0
local RunningNode : Node = nil
local CaptureEvaluation : () -> (Node, number, number)
local RestoreEvaluation : (reader : Node, evaluatingCount : number, depth : number) -> ()

-- A computed with no readers can wait until something reads it. Effects and listeners have no Get, so they always run.
local function CanWaitForRead(node : Node) : boolean
	return node.Dependents == nil and node.Get ~= nil
end

-- None of the native functions yield. Pull stays interpreted because a deep read yields.
@native
function Scheduler.Enqueue(node : Node)
	local Rank = node.Rank
	local Bucket = Buckets[Rank]

	if Bucket == nil then
		Bucket = {}
		Buckets[Rank] = Bucket
	end

	local Size = (BucketSizes[Rank] or 0) + 1

	Bucket[Size] = node
	BucketSizes[Rank] = Size

	if Rank < LowestRank then
		LowestRank = Rank
	end

	if Rank > HighestRank then
		HighestRank = Rank
	end
end

-- Runs queued nodes from low rank to high. Anything queued while running is picked up by the next pass.
@native
local function RunQueue()
	while LowestRank ~= math.huge do
		local StartRank = LowestRank
		local EndRank = HighestRank

		LowestRank = math.huge
		HighestRank = 0
		PassEndRank = EndRank

		for rank = StartRank, EndRank do
			PassRank = rank

			local Bucket = Buckets[rank]

			if Bucket == nil then
				continue
			end

			local Index = 1

			-- The size is read again each time, because running a node can queue more at this rank.
			while Index <= (BucketSizes[rank] or 0) do
				local Node = Bucket[Index]

				Bucket[Index] = nil
				Index += 1

				-- A node whose rank rose since it was queued is also in a later bucket.
				if Node == nil or Node.Status ~= "Dirty" or Node.Rank ~= rank then
					continue
				end

				RunningNode = Node
				Node.Status = "Clean"
				Node.Update(Node)
			end

			BucketSizes[rank] = 0
		end
	end
end

-- Set by Graph, because Tracking and Pull already depend on this module
function Scheduler.SetEvaluationState(capture : () -> (Node, number, number), restore : (reader : Node, evaluatingCount : number, depth : number) -> ())
	CaptureEvaluation = capture
	RestoreEvaluation = restore
end

function Scheduler.Flush()
	if IsFlushing then
		return
	end

	IsFlushing = true
	Hold.IsActive = false

	-- A flush can start inside another node's callback, so an error only undoes what this flush began
	local Reader, EvaluatingCount, Depth = CaptureEvaluation()

	while true do
		local IsSuccess, ErrorMessage = xpcall(RunQueue, debug.traceback)

		if IsSuccess then
			break
		end

		RestoreEvaluation(Reader, EvaluatingCount, Depth)

		if RunningNode.Status == "Evaluating" then
			RunningNode.Status = "Clean"
		end

		-- Nodes that already ran left empty slots, so the pass can restart at the same rank
		LowestRank = math.min(LowestRank, PassRank)
		HighestRank = math.max(HighestRank, PassEndRank)
		task.spawn(error, ErrorMessage, 0)
	end

	RunningNode = nil
	IsFlushing = false
end

local function RunDeferredFlush()
	IsFlushDeferred = false

	-- A batch that is still open flushes when it ends
	if not Batch.IsOpen() then
		Scheduler.Flush()
	end
end

-- Every deferred flush runs on this one thread, because starting a new one each time costs more than a small flush
local FlushThread = coroutine.create(function()
	while true do
		RunDeferredFlush()
		coroutine.yield()
	end
end)

-- Flushes what is queued, unless an outer call will. With DeferUpdates on, only an immediate node flushes right away.
@native
function Scheduler.RequestFlush(isImmediate : boolean?)
	if LowestRank == math.huge or OpenNotifyCount > 0 or IsFlushing then
		return
	end

	-- The setting is only read when no flush is waiting yet
	local BeImmediate = isImmediate or (not IsFlushDeferred and not Configuration.Get("DeferUpdates"))

	if Batch.IsOpen() then
		Hold.IsActive = true
	elseif BeImmediate then
		Scheduler.Flush()
	else
		Hold.IsActive = true

		if not IsFlushDeferred then
			IsFlushDeferred = true
			task.defer(FlushThread)
		end
	end
end

function Scheduler.GetWriteCount() : number
	return WriteCount
end

function Scheduler.Queue(node : Node)
	Scheduler.Enqueue(node)
	Scheduler.RequestFlush(node.IsImmediate)
end

-- Notify asks for the flush once every reader is marked.
@native
local function MarkDirty(node : Node)
	-- A running node already reads the latest values, and a destroyed one never runs again.
	if node.Status ~= "Clean" then
		return
	end

	node.Status = "Dirty"

	if not CanWaitForRead(node) then
		Scheduler.Enqueue(node)
	end
end

-- Called by a state after a write that changed its value.
@native
function Scheduler.Notify(source : any)
	local Dependents = source.Dependents

	if Dependents == nil then
		return
	end

	-- Only plain sources have no rank. A computed that changed is still part of an earlier write.
	if source.Rank == nil then
		WriteCount += 1
	end

	OpenNotifyCount += 1

	for index = 1, #Dependents do
		MarkDirty(Dependents[index])
	end

	OpenNotifyCount -= 1

	Scheduler.RequestFlush(source.IsImmediate)
end

return Scheduler
