--[[
	Graph is the update loop for Seam state.

	A write calls Notify. That marks every direct dependent dirty and pushes it
	onto a queue bucket keyed by rank. Rank is one higher than the deepest
	source that dependent reads, so a node runs after the values it uses.
	Flush walks those buckets from the bottom. Each node evaluates once per
	flush. If its value is unchanged, its own dependents stay asleep.

	use() subscribes a computed. Listen subscribes an effect (OnChanged,
	Inspect, attribute bindings, children). Both are the same queue. Batch
	only delays the flush: while a batch is open, writes queue nodes, and the
	outermost End runs Flush once.

	This is not a signal. Signal.Fire resumes each listener with task.spawn,
	and that resume runs immediately on the same C stack. A listener that
	fires the next Changed nests another spawn. A few hundred deep, that
	overflows. A signal also has no memory of who already ran, so a node with
	two parents evaluates twice, and it fires even when the value did not
	change. The queue is a loop. Depth becomes a rank number, and a shared
	node is a single dirty flag.

	The first read of a chain that has never evaluated is the one place a
	call would still nest: reading .Value runs that computed, which reads the
	previous .Value, and so on. Drive turns that pull into coroutines and
	resumes them from this loop, so a 500-layer read stays flat.

	How to use it

	A state that stores a value calls Graph.Notify(publicObject) after a
	write that actually changed the value. publicObject is the table you
	return. Set __SEAM_STATE = true on that table so use() will track it.
	Value, Spring, Tween, Rendered, and Resource all do this.

	An effect calls Graph.Listen(source, callback). The callback runs in the
	same flush, after anything that source updated. :Disconnect() removes it.
	OnChanged, Inspect, attributes, and children use Listen.

	A computed is a node, not a Listen callback, because it has its own
	dependents. Register(publicObject, node) publishes it. use() calls
	Subscribe(dependency, node) for each state it reads. Reading .Value
	before the node has run calls Drive(evaluate). After evaluate, Notify
	only when the result changed.
]]

-- Imports
local Batch = require(script.Parent.Batch)

local Graph = {}

type Node = {
	Rank : number,
	Dirty : boolean,
	Evaluating : boolean,
	Destroyed : boolean,
	Public : any,
	Sources : {[any] : boolean},
	SourceIndex : {[any] : number},
	Evaluate : () -> (),
}

local Dependents : {[any] : {Node}} = {}
local Ranks : {[any] : number} = {}
local Queue : {[number] : {Node}} = {}
local Tail : {[number] : number} = {}
local MinRank = math.huge
local MaxRank = 0
local Hold = 0
local Flushing = false

local function Enqueue(node : Node)
	local Rank = node.Rank
	local NextTail = (Tail[Rank] or 0) + 1
	local Bucket = Queue[Rank]

	if Bucket == nil then
		Bucket = {}
		Queue[Rank] = Bucket
	end

	Bucket[NextTail] = node
	Tail[Rank] = NextTail

	if Rank < MinRank then
		MinRank = Rank
	end

	if Rank > MaxRank then
		MaxRank = Rank
	end
end

local function Detach(source : any, node : Node)
	local List = Dependents[source]
	local Index = node.SourceIndex[source]

	node.SourceIndex[source] = nil
	node.Sources[source] = nil

	if List == nil or Index == nil then
		return
	end

	local LastIndex = #List
	local Last = List[LastIndex]

	if Index ~= LastIndex and Last ~= nil then
		List[Index] = Last
		Last.SourceIndex[source] = Index
	end

	List[LastIndex] = nil

	if LastIndex == 1 then
		Dependents[source] = nil
	end
end

local function SetRank(node : Node, rank : number, stack : {[Node] : boolean})
	if node.Destroyed or node.Rank >= rank or stack[node] then
		return
	end

	stack[node] = true
	node.Rank = rank

	if node.Public ~= nil then
		Ranks[node.Public] = rank
	end

	if node.Dirty and not node.Evaluating then
		Enqueue(node)
	end

	local List = if node.Public ~= nil then Dependents[node.Public] else nil

	if List ~= nil then
		local NextRank = rank + 1

		for Index = 1, #List do
			SetRank(List[Index], NextRank, stack)
		end
	end

	stack[node] = nil
end

local Driving = false
local Active : {Node} = {}

local function ResetActive()
	for Index = #Active, 1, -1 do
		Active[Index].Evaluating = false
		Active[Index] = nil
	end
end

function Graph.PushActive(node : Node)
	table.insert(Active, node)
end

function Graph.PopActive(node : Node)
	for Index = #Active, 1, -1 do
		if Active[Index] == node then
			table.remove(Active, Index)
			return
		end
	end
end

function Graph.Drive(evaluate : () -> ())
	if Driving then
		coroutine.yield(evaluate)
		return
	end

	Driving = true

	local Current = coroutine.create(evaluate)
	local Waiting : {thread} = {}

	while true do
		local Ok, Request = coroutine.resume(Current)

		if not Ok then
			Driving = false
			ResetActive()
			error(Request, 0)
		end

		if coroutine.status(Current) == "dead" then
			local Parent = table.remove(Waiting)

			if Parent == nil then
				break
			end

			Current = Parent
		else
			table.insert(Waiting, Current)
			Current = coroutine.create(Request)
		end
	end

	Driving = false
end

function Graph.Flush()
	if Flushing then
		return
	end

	Flushing = true

	repeat
		local StartRank = MinRank
		local EndRank = MaxRank

		MinRank = math.huge
		MaxRank = 0

		if StartRank == math.huge then
			break
		end

		for Rank = StartRank, EndRank do
			local Bucket = Queue[Rank]

			if Bucket == nil then
				continue
			end

			local TailIndex = Tail[Rank] or 0
			local Index = 1

			while Index <= TailIndex do
				local Node = Bucket[Index]

				Bucket[Index] = nil
				Index += 1

				if Node ~= nil and Node.Dirty and not Node.Destroyed and Node.Rank == Rank then
					Node.Dirty = false
					Node.Evaluate()
				end

				TailIndex = Tail[Rank] or 0
			end

			Tail[Rank] = 0
		end
	until MinRank == math.huge

	Flushing = false
end

function Graph.MarkDirty(node : Node)
	if node.Destroyed or node.Evaluating or node.Dirty then
		return
	end

	node.Dirty = true
	Enqueue(node)

	if Hold > 0 or Flushing or Batch.IsOpen() then
		return
	end

	Graph.Flush()
end

function Graph.Notify(source : any)
	local List = Dependents[source]

	if List == nil then
		return
	end

	Hold += 1

	local Count = #List

	for Index = 1, Count do
		local Node = List[Index]

		if Node ~= nil then
			Graph.MarkDirty(Node)
		end
	end

	Hold -= 1

	if Hold > 0 or Flushing or Batch.IsOpen() then
		return
	end

	if MinRank ~= math.huge then
		Graph.Flush()
	end
end

function Graph.Register(public : any, node : Node)
	node.Public = public
	Ranks[public] = node.Rank
end

function Graph.Subscribe(source : any, node : Node)
	if node.Sources[source] then
		return
	end

	local List = Dependents[source]

	if List == nil then
		List = {}
		Dependents[source] = List
	end

	local Index = #List + 1

	List[Index] = node
	node.Sources[source] = true
	node.SourceIndex[source] = Index

	local SourceRank = Ranks[source] or 0

	if node.Rank < SourceRank + 1 then
		SetRank(node, SourceRank + 1, {})
	end
end

function Graph.Unsubscribe(source : any, node : Node)
	if node.Sources[source] ~= true then
		return
	end

	Detach(source, node)
end

function Graph.Listen(source : any, callback : () -> ())
	local Listener : Node = {
		Rank = 1,
		Dirty = false,
		Evaluating = false,
		Destroyed = false,
		Public = nil,
		Sources = {},
		SourceIndex = {},
		Evaluate = function() end,
	}

	function Listener.Evaluate()
		if Listener.Destroyed then
			return
		end

		callback()
	end

	Graph.Subscribe(source, Listener)

	local Connection = {
		Connected = true,
	}

	function Connection:Disconnect()
		if not self.Connected then
			return
		end

		self.Connected = false
		Listener.Destroyed = true
		Graph.Unsubscribe(source, Listener)
	end

	return Connection
end

function Graph.DestroyNode(node : Node)
	node.Destroyed = true

	local Stale = {}

	for Source in node.Sources do
		table.insert(Stale, Source)
	end

	for _, Source in Stale do
		Detach(Source, node)
	end

	local Public = node.Public

	if Public == nil then
		return
	end

	local List = Dependents[Public]

	if List ~= nil then
		for Index = 1, #List do
			local Dependent = List[Index]

			Dependent.Sources[Public] = nil
			Dependent.SourceIndex[Public] = nil
		end
	end

	Dependents[Public] = nil
	Ranks[Public] = nil
end

Batch.SetGraphFlush(Graph.Flush)

return Graph
