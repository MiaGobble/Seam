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
local IsDrivingSegments = false
local FreshNodes : {[Node] : boolean} = setmetatable({}, {__mode = "k"}) :: any -- Up to date as of FreshWriteCount
local FreshWriteCount = 0

Pull.CurrentDepth = 0 -- Nested calls in the current segment

-- Runs nodes in segment coroutines until the first one and everything it waited on have finished.
local function RunInSegments(node : Node)
	IsDrivingSegments = true

	local ParentDepth = Pull.CurrentDepth
	local Waiting : {thread} = {}
	local WaitingDepths : {number} = {}
	local Current = coroutine.create(node.Update)
	local StartingNode = node

	Pull.CurrentDepth = 0

	while true do
		-- A new segment starts with its node. A waiting segment resumes with nothing.
		local IsSuccess, RequestedNode = coroutine.resume(Current, StartingNode)

		StartingNode = nil

		if not IsSuccess then
			IsDrivingSegments = false
			Pull.CurrentDepth = ParentDepth
			error(RequestedNode, 0)
		end

		if coroutine.status(Current) ~= "dead" then
			-- The segment is full and needs RequestedNode first.
			table.insert(Waiting, Current)
			table.insert(WaitingDepths, Pull.CurrentDepth)
			Pull.CurrentDepth = 0
			Current = coroutine.create(RequestedNode.Update)
			StartingNode = RequestedNode
		elseif #Waiting > 0 then
			Current = table.remove(Waiting) :: thread
			Pull.CurrentDepth = table.remove(WaitingDepths) :: number
		else
			break
		end
	end

	IsDrivingSegments = false
	Pull.CurrentDepth = ParentDepth
end

local function RunNested(node : Node)
	if Pull.CurrentDepth < SEGMENT_DEPTH then
		Pull.CurrentDepth += 1
		node.Update(node)
		Pull.CurrentDepth -= 1
	elseif IsDrivingSegments then
		coroutine.yield(node) -- This segment is full, so RunInSegments runs the node in a new one
	else
		RunInSegments(node)
	end
end

-- Brings a stale computed up to date now.
function Pull.Run(node : Node)
	if Pull.CurrentDepth > 0 or IsDrivingSegments then
		RunNested(node)
		return
	end

	local Reader, EvaluatingCount = Tracking.Capture()

	-- The outermost pull cleans up if anything in the chain throws.
	local IsSuccess, ErrorMessage = pcall(RunNested, node)

	if not IsSuccess then
		Pull.CurrentDepth = 0
		IsDrivingSegments = false
		Tracking.Restore(Reader, EvaluatingCount)
		error(ErrorMessage, 0)
	end
end

local function IsLowerRank(a : Node, b : Node) : boolean
	return a.Rank < b.Rank
end

-- Lists this computed and every one it depends on, however far up, skipping the ones already up to date.
local function CollectStaleNodes(node : Node) : {Node}
	local Nodes = {node}
	local IsCollected = {}

	-- The list grows while it is read, and ipairs also visits what was added
	for _, current in ipairs(Nodes) do
		for pairIndex = 1, #current, 2 do
			local Source = current[pairIndex]

			-- A plain source has no rank, and is always up to date
			if Source.Rank == nil or IsCollected[Source] or FreshNodes[Source] then
				continue
			end

			IsCollected[Source] = true
			table.insert(Nodes, Source)
		end
	end

	return Nodes
end

-- Brings a computed that looks clean up to date, along with everything it depends on.
function Pull.Refresh(node : Node)
	local WriteCount = Scheduler.WriteCount

	if FreshWriteCount ~= WriteCount then
		table.clear(FreshNodes)
		FreshWriteCount = WriteCount
	end

	if FreshNodes[node] then
		return
	end

	local Nodes = CollectStaleNodes(node)

	-- Lowest rank first, so each one is only run after everything it reads
	table.sort(Nodes, IsLowerRank)

	for _, current in Nodes do
		if current.Status == "Dirty" then
			Pull.Run(current)
		end
	end

	-- A callback that wrote to a state made this check out of date
	if Scheduler.WriteCount ~= WriteCount then
		return
	end

	for _, current in Nodes do
		FreshNodes[current] = true
	end
end

return Pull
