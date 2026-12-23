--[[
	Reading a computed that has never run, or that was left dirty, runs it
	right there. If it reads another stale computed, that one runs inside
	it, and so on down the chain.

	Up to SEGMENT_DEPTH levels this is a plain nested call. Past that the C
	stack would overflow, so the rest of the chain runs in segments: each
	segment is a coroutine with a fresh stack. A full segment yields the
	node it wants to read. The driver starts a new segment for that node,
	and resumes the waiting one once it finishes, so the parent continues
	exactly where it stopped.

	While updates are held back, by a batch or by DeferUpdates, a write has
	only reached its direct readers. A computed further down still looks
	clean, so Refresh brings everything it reads up to date before the read.

	Not native: a full segment yields, and a yield cannot cross a native frame.
]]

local Pull = {}

-- Types
type Node = any

-- Constants
const SEGMENT_DEPTH = 128

-- Imports
local Scheduler = require(script.Parent.Scheduler)
local Tracking = require(script.Parent.Tracking)

-- Variables
local Depth = 0 -- Nested calls in the current segment
local IsDrivingSegments = false
local FreshNodes : {[Node] : boolean} = setmetatable({}, {__mode = "k"}) :: any -- Up to date as of FreshWriteCount
local FreshWriteCount = 0

-- Runs nodes in segment coroutines until the first one and everything it waited on have finished.
local function RunInSegments(node : Node)
	if IsDrivingSegments then
		coroutine.yield(node)
		return
	end

	IsDrivingSegments = true

	local ParentDepth = Depth
	local Waiting : {thread} = {}
	local WaitingDepths : {number} = {}
	local Current = coroutine.create(node.Update)
	local StartingNode = node

	Depth = 0

	while true do
		-- A new segment starts with its node. A waiting segment resumes with nothing.
		local IsSuccess, RequestedNode = coroutine.resume(Current, StartingNode)

		StartingNode = nil

		if not IsSuccess then
			IsDrivingSegments = false
			Depth = ParentDepth
			error(RequestedNode, 0)
		end

		if coroutine.status(Current) ~= "dead" then
			-- The segment is full and needs RequestedNode first.
			table.insert(Waiting, Current)
			table.insert(WaitingDepths, Depth)
			Depth = 0
			Current = coroutine.create(RequestedNode.Update)
			StartingNode = RequestedNode
		elseif #Waiting > 0 then
			Current = table.remove(Waiting) :: thread
			Depth = table.remove(WaitingDepths) :: number
		else
			break
		end
	end

	IsDrivingSegments = false
	Depth = ParentDepth
end

local function RunNested(node : Node)
	if Depth >= SEGMENT_DEPTH then
		-- Question for Claude: Why do we need to separate RunInSegments as another function?
		-- I feel like having it separated can be a bit weird. Does it not affect performance?
		RunInSegments(node)
		return
	end

	Depth += 1
	node.Update(node)
	Depth -= 1
end

-- Brings a stale computed up to date now.
function Pull.Run(node : Node)
	if Depth > 0 or IsDrivingSegments then
		RunNested(node)
		return
	end

	local Reader, EvaluatingCount = Tracking.Capture()

	-- The outermost pull cleans up if anything in the chain throws.
	local IsSuccess, ErrorMessage = pcall(RunNested, node)

	if not IsSuccess then
		Depth = 0
		IsDrivingSegments = false
		Tracking.Restore(Reader, EvaluatingCount)
		error(ErrorMessage, 0)
	end
end

local function IsLowerRank(a : Node, b : Node) : boolean
	return a.Rank < b.Rank
end

-- Finds every computed this one depends on, however far up, skipping the ones already up to date.
local function CollectSources(node : Node) : {Node}
	local Sources = {}
	local IsCollected = {}
	local Current = node
	local Index = 0

	while Current ~= nil do
		for pairIndex = 1, #Current, 2 do
			local Source = Current[pairIndex]

			-- A plain source has no rank, and is always up to date
			if Source.Rank ~= nil and not IsCollected[Source] and not FreshNodes[Source] then
				IsCollected[Source] = true
				table.insert(Sources, Source)
			end
		end

		Index += 1
		Current = Sources[Index]
	end

	return Sources
end

-- Runs the stale computeds a clean one depends on. If any of them changed, the clean one ends up dirty.
function Pull.Refresh(node : Node)
	local WriteCount = Scheduler.GetWriteCount()

	if FreshWriteCount ~= WriteCount then
		table.clear(FreshNodes)
		FreshWriteCount = WriteCount
	end

	if FreshNodes[node] then
		return
	end

	local Sources = CollectSources(node)

	-- Lowest rank first, so each one is only run after everything it reads
	table.sort(Sources, IsLowerRank)

	for _, source in Sources do
		if source.Status == "Dirty" then
			Pull.Run(source)
		end
	end

	-- A callback that wrote to a state made this check out of date
	if Scheduler.GetWriteCount() ~= WriteCount then
		return
	end

	for _, source in Sources do
		FreshNodes[source] = true
	end

	FreshNodes[node] = true
end

function Pull.GetDepth() : number
	return Depth
end

function Pull.SetDepth(depth : number)
	Depth = depth
end

return Pull
