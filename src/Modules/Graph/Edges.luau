--[[
	The links between nodes. Every link is stored on both ends:

	- The source keeps its readers in its Dependents list.
	- The reader keeps (source, index) pairs in its own array part, where
	  index is the reader's position in that source's Dependents. With it,
	  unlinking is a swap-remove instead of a search.

	So node[1] is its first source, node[2] its index in that source's
	Dependents, node[3] the second source, and so on.

	A reader's rank is one more than the highest rank it reads. A plain
	source such as a Value has no Rank and counts as 0. Rank only goes up.
]]

local Edges = {}

-- Types
type Node = any

-- Imports
local Scheduler = require(script.Parent.Scheduler)

-- Variables
local RaisingNodes : {[Node] : boolean} = {} -- Guards SetRank against a cycle

-- Returns where the pair for this source starts in the node's array part, searching from startIndex on.
function Edges.FindSource(node : Node, source : any, startIndex : number) : number?
	for index = startIndex, #node, 2 do
		if node[index] == source then
			return index
		end
	end

	return nil
end

-- Drops a source that is being destroyed from one of its readers. The reader can be in the middle of a run, so the
-- other pairs stay in read order, and ReadIndex stays on the same pair.
function Edges.ForgetSource(node : Node, source : any)
	local PairIndex = Edges.FindSource(node, source, 1)

	if PairIndex == nil then
		return
	end

	table.remove(node, PairIndex + 1)
	table.remove(node, PairIndex)

	if node.ReadIndex ~= nil and PairIndex < node.ReadIndex then
		node.ReadIndex -= 2
	end
end

-- Raises a node's rank, then its readers'. A dirty node is queued again at the new rank.
function Edges.SetRank(node : Node, rank : number)
	if node.Status == "Destroyed" or node.Rank >= rank or RaisingNodes[node] then
		return
	end

	RaisingNodes[node] = true
	node.Rank = rank

	if node.Status == "Dirty" then
		Scheduler.Enqueue(node)
	end

	local Dependents = node.Dependents

	if Dependents ~= nil then
		for index = 1, #Dependents do
			Edges.SetRank(Dependents[index], rank + 1)
		end
	end

	RaisingNodes[node] = nil
end

-- Makes changes to the node flush right away. Its sources are marked too, because a change to them is a change to
-- the node. Like a rank, the mark is never taken back.
function Edges.SetImmediate(node : any)
	if node.IsImmediate then
		return
	end

	node.IsImmediate = true

	for index = 1, #node, 2 do
		Edges.SetImmediate(node[index])
	end
end

-- Links a source the node is not linked to yet.
function Edges.Subscribe(source : any, node : Node)
	local Dependents = source.Dependents

	if Dependents == nil then
		Dependents = {}
		source.Dependents = Dependents
	end

	local DependentIndex = #Dependents + 1
	local PairIndex = #node + 1

	Dependents[DependentIndex] = node
	node[PairIndex] = source
	node[PairIndex + 1] = DependentIndex

	Edges.SetRank(node, (source.Rank or 0) + 1)

	if node.IsImmediate then
		Edges.SetImmediate(source)
	end

	-- A computed that was left dirty for lack of readers has one now.
	if source.Status == "Dirty" then
		Scheduler.Queue(source)
	end
end

-- Unlinks the source at pairIndex with a swap-remove on both ends. On the source's end, that moves another reader, so
-- the index it stored is fixed.
function Edges.Unsubscribe(node : Node, pairIndex : number)
	local Source = node[pairIndex]
	local Dependents = Source.Dependents
	local DependentIndex = node[pairIndex + 1]

	if Dependents ~= nil then
		local LastIndex = #Dependents
		local Moved = Dependents[LastIndex]

		if DependentIndex ~= LastIndex then
			Dependents[DependentIndex] = Moved

			-- Readers of one source often read the same list of sources, so look in the same place first
			local MovedPairIndex = if Moved[pairIndex] == Source then pairIndex else Edges.FindSource(Moved, Source, 1)

			if MovedPairIndex ~= nil then
				Moved[MovedPairIndex + 1] = DependentIndex
			end
		end

		Dependents[LastIndex] = nil

		if LastIndex == 1 then
			Source.Dependents = nil
		end
	end

	local LastPairIndex = #node - 1

	node[pairIndex] = node[LastPairIndex]
	node[pairIndex + 1] = node[LastPairIndex + 1]
	node[LastPairIndex + 1] = nil
	node[LastPairIndex] = nil
end

return Edges
