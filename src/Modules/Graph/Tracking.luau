--[[
	Step 3 of an update: a node runs its callback, and the reads it makes
	become its sources.

	Evaluate runs the callback with Use. Commit then links whatever Use saw.

	Most runs read the same sources in the same order as the run before, so
	Use compares each read with the next source pair on the node (see
	Edges) and moves ReadIndex past it. While they match, nothing is linked
	or unlinked. At the first read that differs, IsReadStable turns off,
	ReadIndex stops where the match ended, and the rest of the run's reads
	are collected in a list. Commit then relinks: the matching prefix stays,
	the collected reads are appended, and sources nobody read this time are
	unlinked.
]]

local Tracking = {}

-- Types
type Node = any

-- Imports
local Utilities = script.Parent.Parent.Parent.Constructors.Utilities
local Edges = require(script.Parent.Edges)
local IsState = require(Utilities.IsState)

-- Variables
local Reader : Node = nil -- The node whose callback is running
local Evaluating : {Node} = {} -- Nodes between Evaluate and Commit, innermost last. Restore clears their flags after an error
local EvaluatingCount = 0
local NewReadsByDepth : {{any}} = {} -- Reads collected after a run stops matching, one reusable list per nesting depth

local function WasReadBefore(node : Node, source : any, endIndex : number) : boolean
	for index = 1, endIndex - 2, 2 do
		if node[index] == source then
			return true
		end
	end

	return false
end

local function GetNewReads() : {any}
	local NewReads = NewReadsByDepth[EvaluatingCount]

	if NewReads == nil then
		NewReads = {}
		NewReadsByDepth[EvaluatingCount] = NewReads
	end

	return NewReads
end

-- Makes the node's source pairs match this run: the matching prefix, then the new reads, in read order.
local function Relink(node : Node)
	local NewReads = GetNewReads() -- Holds each source once, and none from the prefix (see Use)
	local FirstNewIndex = math.min(node.ReadIndex, #node + 1) -- A source destroyed during the run took its pair with it

	-- Drop the sources nobody read. Unsubscribe swaps the last pair into this index, so only move on after a kept one.
	local Index = FirstNewIndex

	while Index <= #node do
		local Source = node[Index]

		if table.find(NewReads, Source) then
			Index += 2
		else
			Edges.Unsubscribe(Source, node)
		end
	end

	-- Link what is missing, then put every pair at its read position so the next run can compare in order.
	for position, source in NewReads do
		local Found = Edges.FindSource(node, source)

		if Found == nil then
			Edges.Subscribe(source, node)
			Found = #node - 1
		end

		local Target = FirstNewIndex + (position - 1) * 2

		if Found ~= Target then
			node[Found], node[Target] = node[Target], node[Found]
			node[Found + 1], node[Target + 1] = node[Target + 1], node[Found + 1]
		end
	end

	table.clear(NewReads)
end

function Tracking.Use(value : any)
	local Node = Reader
	local Cursor = Node.ReadIndex

	if Node.IsReadStable then
		-- Same source as last run, in the same place. It was linked as a state, so there is nothing to check.
		if value ~= nil and Node[Cursor] == value then
			Node.ReadIndex = Cursor + 2
			return value:Get()
		end

		if not IsState(value) then
			return value
		end

		-- A second read of a source already seen this run.
		if WasReadBefore(Node, value, Cursor) then
			return value:Get()
		end

		Node.IsReadStable = false
	elseif not IsState(value) then
		return value
	elseif WasReadBefore(Node, value, Cursor) or table.find(GetNewReads(), value) then
		return value:Get()
	end

	table.insert(GetNewReads(), value)
	return value:Get()
end

-- Runs the callback and tracks its reads. The node stays marked as evaluating until Commit.
function Tracking.Evaluate(node : Node) : any
	EvaluatingCount += 1
	Evaluating[EvaluatingCount] = node

	node.Status = "Evaluating"
	node.ReadIndex = 1
	node.IsReadStable = true

	local PreviousReader = Reader

	Reader = node

	local Result = node.Callback(Tracking.Use)

	Reader = PreviousReader

	return Result
end

-- Links the reads from Evaluate, then marks the node clean.
-- Linking can flush, and this run already read the sources it is linking, so it stays Evaluating until the end.
function Tracking.Commit(node : Node)
	-- Nearly every run reads the same sources again, in order, and has nothing to link
	if not node.IsReadStable or node.ReadIndex <= #node then
		if node.Status == "Destroyed" then
			table.clear(GetNewReads())
		else
			Relink(node)
		end
	end

	Evaluating[EvaluatingCount] = nil
	EvaluatingCount -= 1

	if node.Status == "Evaluating" then
		node.Status = "Clean"
	end
end

-- The reader and evaluation depth right now, for Restore to go back to
function Tracking.Capture() : (Node, number)
	return Reader, EvaluatingCount
end

-- Goes back to a captured point after an error, and marks clean every node that started evaluating since.
function Tracking.Restore(reader : Node, evaluatingCount : number)
	for index = EvaluatingCount, evaluatingCount + 1, -1 do
		local Node = Evaluating[index]

		if Node.Status == "Evaluating" then
			Node.Status = "Clean"
		end

		Evaluating[index] = nil

		local NewReads = NewReadsByDepth[index]

		if NewReads ~= nil then
			table.clear(NewReads)
		end
	end

	EvaluatingCount = evaluatingCount
	Reader = reader
end

return Tracking
