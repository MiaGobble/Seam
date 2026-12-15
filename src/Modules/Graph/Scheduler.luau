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
	outermost one flushes.
]]

local Scheduler = {}

-- Types
type Node = any

-- Imports
local Batch = require(script.Parent.Parent.Batch)

-- Variables
local Buckets : {[number] : {Node}} = {} -- Queued nodes, by rank
local BucketSizes : {[number] : number} = {}
local LowestRank = math.huge -- math.huge means nothing is queued
local HighestRank = 0
local OpenNotifyCount = 0
local IsFlushing = false

local function CanFlushNow() : boolean
	return OpenNotifyCount == 0 and not IsFlushing and not Batch.IsOpen()
end

-- A computed with no readers can wait until something reads it. Effects and listeners have no Get, so they always run.
local function ShouldDefer(node : Node) : boolean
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
function Scheduler.Flush()
	if IsFlushing then
		return
	end

	IsFlushing = true

	while LowestRank ~= math.huge do
		local StartRank = LowestRank
		local EndRank = HighestRank

		LowestRank = math.huge
		HighestRank = 0

		for rank = StartRank, EndRank do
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

				Node.Status = "Clean"
				Node.Update(Node)
			end

			BucketSizes[rank] = 0
		end
	end

	IsFlushing = false
end

-- Queues a dirty node, and flushes unless an outer call will.
function Scheduler.Queue(node : Node)
	Scheduler.Enqueue(node)

	if CanFlushNow() then
		Scheduler.Flush()
	end
end

@native
function Scheduler.MarkDirty(node : Node)
	-- A running node already reads the latest values, and a destroyed one never runs again.
	if node.Status ~= "Clean" then
		return
	end

	node.Status = "Dirty"

	if ShouldDefer(node) then
		return
	end

	Scheduler.Queue(node)
end

-- Called by a state after a write that changed its value.
@native
function Scheduler.Notify(source : any)
	local Dependents = source.Dependents

	if Dependents == nil then
		return
	end

	OpenNotifyCount += 1

	for index = 1, #Dependents do
		Scheduler.MarkDirty(Dependents[index])
	end

	OpenNotifyCount -= 1

	if LowestRank ~= math.huge and CanFlushNow() then
		Scheduler.Flush()
	end
end

return Scheduler
