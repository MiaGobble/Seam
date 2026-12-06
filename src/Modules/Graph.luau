--[[
	Graph is the update loop for Seam state.

	A write calls Notify. That marks every direct dependent dirty and pushes it
	onto a queue bucket keyed by rank. Rank is one higher than the deepest
	source that dependent reads, so a node runs after the values it uses.
	Flush walks those buckets from the bottom. Each node evaluates once per
	flush. If its value is unchanged, its own dependents stay asleep.

	use() subscribes a computed. Listen subscribes an effect (OnChanged,
	Inspect, attribute bindings, children). Both are the same queue. A
	computed with no listener stays dirty until something reads it. A
	computed whose readers are already dirty stays dirty until one of those
	readers pulls it. Batch only delays the flush: while a batch is open,
	writes queue nodes, and the outermost End runs Flush once.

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

local Graph = {}

-- Types
type Node = {
	Rank : number,
	IsDirty : boolean,
	IsEvaluating : boolean,
	IsDestroyed : boolean,
	Public : any,
	Sources : {[any] : boolean},
	SourceIndex : {[any] : number},
	Evaluate : () -> (),
}

-- Imports
local Batch = require(script.Parent.Batch)

-- Variables
local Dependents : {[any] : {Node}} = {}
local Ranks : {[any] : number} = {}
local Queue : {[number] : {Node}} = {}
local Tail : {[number] : number} = {} -- Next free slot in that rank's bucket
local MinRank = math.huge -- Lowest queued rank. math.huge means the queue is empty.
local MaxRank = 0
local Hold = 0 -- Open Notify calls. Flush waits until this is 0.
local IsFlushing = false
local IsDriving = false
local Active : {Node} = {}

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

-- Swap-remove, so the node that moves keeps a valid SourceIndex.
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

-- Rank only goes up. A dirty node is requeued, and its readers rise with it.
local function SetRank(node : Node, rank : number, stack : {[Node] : boolean})
	if node.IsDestroyed or node.Rank >= rank or stack[node] then
		return
	end

	stack[node] = true
	node.Rank = rank

	if node.Public ~= nil then
		Ranks[node.Public] = rank
	end

	if node.IsDirty and not node.IsEvaluating then
		Enqueue(node)
	end

	local List = if node.Public ~= nil then Dependents[node.Public] else nil

	if List ~= nil then
		local NextRank = rank + 1

		for index = 1, #List do
			SetRank(List[index], NextRank, stack)
		end
	end

	stack[node] = nil
end

local function ResetActive()
	for index = #Active, 1, -1 do
		Active[index].IsEvaluating = false
		Active[index] = nil
	end
end

function Graph.PushActive(node : Node)
	table.insert(Active, node)
end

function Graph.PopActive(node : Node)
	for index = #Active, 1, -1 do
		if Active[index] == node then
			table.remove(Active, index)
			return
		end
	end
end

-- Nested .Value reads resume here, so a deep chain does not nest.
function Graph.Drive(evaluate : () -> ())
	if IsDriving then
		coroutine.yield(evaluate)
		return
	end

	IsDriving = true

	local Current = coroutine.create(evaluate)
	local Waiting : {thread} = {}

	while true do
		local IsSuccess, Request = coroutine.resume(Current)

		if not IsSuccess then
			IsDriving = false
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

	IsDriving = false
end

-- Runs dirty nodes from low rank to high. Work past this span runs on the next pass.
function Graph.Flush()
	if IsFlushing then
		return
	end

	IsFlushing = true

	repeat
		local StartRank = MinRank
		local EndRank = MaxRank

		MinRank = math.huge
		MaxRank = 0

		if StartRank == math.huge then
			break
		end

		for rank = StartRank, EndRank do
			local Bucket = Queue[rank]

			if Bucket == nil then
				continue
			end

			local TailIndex = Tail[rank] or 0
			local Index = 1

			while Index <= TailIndex do
				local QueuedNode = Bucket[Index]

				Bucket[Index] = nil
				Index += 1

				if QueuedNode ~= nil and QueuedNode.IsDirty and not QueuedNode.IsDestroyed and QueuedNode.Rank == rank then
					QueuedNode.IsDirty = false
					QueuedNode.Evaluate()
				end

				TailIndex = Tail[rank] or 0
			end

			Tail[rank] = 0
		end
	until MinRank == math.huge

	IsFlushing = false
end

-- A computed can wait. An effect or listener cannot: it has no public object.
local function ShouldDefer(node : Node) : boolean
	if node.Public == nil then
		return false
	end

	local List = Dependents[node.Public]

	if List == nil then
		return true
	end

	for index = 1, #List do
		local Dependent = List[index]

		if Dependent.IsDestroyed then
			continue
		end

		-- A listener is still clean, or a computed has not been marked yet.
		if Dependent.Public == nil or not Dependent.IsDirty then
			return false
		end
	end

	return true
end

local function Queue(node : Node)
	Enqueue(node)

	if Hold > 0 or IsFlushing or Batch.IsOpen() then
		return
	end

	Graph.Flush()
end

-- Queues the node once. Flush waits while Notify, Flush, or a batch is open.
function Graph.MarkDirty(node : Node)
	if node.IsDestroyed or node.IsEvaluating or node.IsDirty then
		return
	end

	node.IsDirty = true

	if ShouldDefer(node) then
		return
	end

	Queue(node)
end

-- Marks each direct dependent, then flushes from the outermost call.
function Graph.Notify(source : any)
	local List = Dependents[source]

	if List == nil then
		return
	end

	Hold += 1

	local Count = #List

	for index = 1, Count do
		local Dependent = List[index]

		if Dependent ~= nil then
			Graph.MarkDirty(Dependent)
		end
	end

	Hold -= 1

	if Hold > 0 or IsFlushing or Batch.IsOpen() then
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

-- Links the read, and lifts this node to one rank above the source.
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

	-- A listener subscribed after the write still needs the pending value.
	if typeof(source) == "table" then
		local SourceNode = rawget(source, "__SEAM_NODE")

		if SourceNode ~= nil and SourceNode.IsDirty and not SourceNode.IsEvaluating and not ShouldDefer(SourceNode) then
			Queue(SourceNode)
		end
	end
end

function Graph.Unsubscribe(source : any, node : Node)
	if node.Sources[source] ~= true then
		return
	end

	Detach(source, node)
end

-- An effect on the same queue. It has no public object, so nothing reads it.
function Graph.Listen(source : any, callback : () -> ())
	local Listener = {
		Rank = 1,
		IsDirty = false,
		IsEvaluating = false,
		IsDestroyed = false,
		Public = nil,
		Sources = {},
		SourceIndex = {},
	}

	function Listener.Evaluate()
		if Listener.IsDestroyed or Listener.IsEvaluating then
			return
		end

		-- A write inside the callback notifies this node. MarkDirty skips a node
		-- that is evaluating, so the flush does not run the same listener again.
		Listener.IsEvaluating = true
		callback()
		Listener.IsEvaluating = false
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
		Listener.IsDestroyed = true
		Graph.Unsubscribe(source, Listener)
	end

	return Connection
end

-- Unlinks this node from its sources and its readers. Readers stay alive.
function Graph.DestroyNode(node : Node)
	node.IsDestroyed = true

	local Stale = {}

	for source in node.Sources do
		table.insert(Stale, source)
	end

	for _, source in Stale do
		Detach(source, node)
	end

	local Public = node.Public

	if Public == nil then
		return
	end

	local List = Dependents[Public]

	if List ~= nil then
		for index = 1, #List do
			local Dependent = List[index]

			Dependent.Sources[Public] = nil
			Dependent.SourceIndex[Public] = nil
		end
	end

	Dependents[Public] = nil
	Ranks[Public] = nil
end

Batch.SetGraphFlush(Graph.Flush)

return Graph
