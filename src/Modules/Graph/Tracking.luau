--[[
	Step 3 of an update: a node runs its callback, and the reads it makes
	become its sources.

	Evaluate runs the callback with Use. Commit then links whatever Use saw.

	Most runs read the same sources in the same order as the run before, so
	Use first compares each read with the next pair in node.Sources. While
	they match, nothing is linked or unlinked. At the first read that
	differs, the rest of the run's reads are collected in NewReads, and
	Commit relinks: the matching prefix stays, NewReads are appended, and
	sources nobody read this time are unlinked.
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

-- Nodes that are evaluating, innermost last. Pull clears their flags if a read throws.
local Evaluating : {Node} = {}
local EvaluatingCount = 0

local function WasReadBefore(sources : {any}, source : any, endIndex : number) : boolean
	for index = 1, endIndex - 2, 2 do
		if sources[index] == source then
			return true
		end
	end

	return false
end

-- Switches from comparing to collecting, starting at this pair.
local function Diverge(node : Node, pairIndex : number)
	node.IsReadStable = false
	node.DivergeIndex = pairIndex

	local NewReads = node.NewReads

	if NewReads == nil then
		node.NewReads = {}
	else
		table.clear(NewReads)
	end
end

function Tracking.Use(value : any)
	if not IsState(value) then
		return value
	end

	local Node = Reader
	local Sources = Node.Sources

	if Node.IsReadStable then
		local Cursor = Node.ReadIndex

		-- Same source as last run, in the same place.
		if Sources[Cursor] == value then
			Node.ReadIndex = Cursor + 2
			return value:Get()
		end

		-- A second read of a source already seen this run.
		if WasReadBefore(Sources, value, Cursor) then
			return value:Get()
		end

		Diverge(Node, Cursor)
	elseif WasReadBefore(Sources, value, Node.DivergeIndex) or table.find(Node.NewReads, value) then
		return value:Get()
	end

	table.insert(Node.NewReads, value)
	return value:Get()
end

-- Makes node.Sources match this run: the matching prefix, then NewReads, in read order.
local function Relink(node : Node)
	local Sources = node.Sources
	local NewReads = node.NewReads
	local Wanted = {}

	for index = 1, node.DivergeIndex - 2, 2 do
		table.insert(Wanted, Sources[index])
	end

	for _, source in NewReads do
		if not table.find(Wanted, source) then
			table.insert(Wanted, source)
		end
	end

	table.clear(NewReads)

	-- Unsubscribe swaps the last pair into this index, so only move on after a kept source.
	local Index = 1

	while Index <= #Sources do
		local Source = Sources[Index]

		if table.find(Wanted, Source) then
			Index += 2
		else
			Edges.Unsubscribe(Source, node)
		end
	end

	-- Link what is missing, then put every pair at its read position so the next run can compare in order.
	for position, source in Wanted do
		local Found = Edges.FindSource(node, source)

		if Found == nil then
			Edges.Subscribe(source, node)
			Found = #Sources - 1
		end

		local Target = position * 2 - 1

		if Found ~= Target then
			Sources[Found], Sources[Target] = Sources[Target], Sources[Found]
			Sources[Found + 1], Sources[Target + 1] = Sources[Target + 1], Sources[Found + 1]
		end
	end
end

-- Runs the callback and tracks its reads. The node stays marked as evaluating until Commit.
function Tracking.Evaluate(node : Node) : any
	EvaluatingCount += 1
	Evaluating[EvaluatingCount] = node

	node.IsEvaluating = true
	node.IsDirty = false
	node.ReadIndex = 1
	node.IsReadStable = true

	local PreviousReader = Reader

	Reader = node

	local Result = node.Callback(Tracking.Use)

	Reader = PreviousReader
	Evaluating[EvaluatingCount] = nil
	EvaluatingCount -= 1

	return Result
end

-- Links the reads from Evaluate, then clears the evaluating flag.
-- Linking can flush, and this run already read the sources it is linking, so the flag stays on until the end.
function Tracking.Commit(node : Node)
	if node.IsDestroyed then
		node.IsEvaluating = false
		return
	end

	if node.IsReadStable then
		-- Every source was read again, in order.
		if node.ReadIndex > #node.Sources then
			node.IsEvaluating = false
			return
		end

		-- This run stopped early. The sources it skipped are dropped.
		Diverge(node, node.ReadIndex)
	end

	Relink(node)
	node.IsEvaluating = false
end

-- Clears the evaluating flag on every node a failed read left running.
function Tracking.Reset()
	for index = EvaluatingCount, 1, -1 do
		Evaluating[index].IsEvaluating = false
		Evaluating[index] = nil
	end

	EvaluatingCount = 0
	Reader = nil
end

return Tracking
