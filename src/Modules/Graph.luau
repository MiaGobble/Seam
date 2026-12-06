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
	previous .Value, and so on. Drive calls the next computed directly, so
	the parent continues after that call returns. After 128 layers the rest
	of the chain runs in segments. Each segment is one coroutine with its
	own stack, and an explicit stack of those segments keeps the parent
	paused until the child segment returns.

	A node is one array. Rank, flags, and the evaluate function sit in the
	header. Each source follows as a (source, backIndex) pair, in the order
	the callback reads it. backIndex is that node's slot in the source's
	dependent list, so unsubscribe can swap-remove.

	How to use it

	A state that stores a value calls Graph.Notify(publicObject) after a
	write that actually changed the value. publicObject is the table you
	return. Set __SEAM_STATE = true on that table so use() will track it.
	Value, Spring, Tween, Rendered, and Resource all do this.

	An effect calls Graph.Listen(source, callback). The callback runs in the
	same flush, after anything that source updated. :Disconnect() removes it.
	OnChanged, Inspect, attributes, and children use Listen.

	A computed is a node, not a Listen callback, because it has its own
	dependents. CreateNode() allocates the array. Register(publicObject, node)
	publishes it. use() calls Subscribe(dependency, node) for each state it
	reads. Reading .Value before the node has run calls Drive(evaluate).
	After evaluate, Notify only when the result changed.
]]

local Graph = {}

-- Types
type Node = {any}

-- Constants
-- Slots 1 to 4 stay hot: rank, flags, the public object, the evaluate function.
local RANK = 1
local FLAGS = 2
local PUBLIC = 3
local EVALUATE = 4
local NSRC = 5 -- First free source slot. Pairs occupy SourceOrigin .. NSRC - 1.
local SRC1 = 7

local DIRTY = 1
local EVALUATING = 2
local DESTROYED = 4
local SEGMENT = 128 -- Direct calls stay under this. The rest is a stack of segment coroutines.

-- TrackedRead walks pairs with these. They do not change after load.
Graph.SourceOrigin = SRC1
Graph.NextSourceSlot = NSRC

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
local Depth = 0
local Active : {Node} = {}
local ActiveCount = 0
local RankStack : {[Node] : boolean} = {}

-- Native. None of these yield. Drive stays interpreted because a nested pull yields.
@native
local function Enqueue(node : Node)
	local Rank = node[RANK]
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

local function FindSource(node : Node, source : any) : number?
	local Limit = node[NSRC]

	for slot = SRC1, Limit - 1, 2 do
		if node[slot] == source then
			return slot
		end
	end

	return nil
end

-- Drops the pair only. The source's dependent list is left alone.
local function ForgetPair(node : Node, source : any)
	local Slot = FindSource(node, source)

	if Slot == nil then
		return
	end

	local LastSlot = node[NSRC] - 2

	if Slot ~= LastSlot then
		node[Slot] = node[LastSlot]
		node[Slot + 1] = node[LastSlot + 1]
	end

	node[LastSlot] = nil
	node[LastSlot + 1] = nil
	node[NSRC] = LastSlot
end

-- Swap-remove, so the node that moves keeps a valid back index.
local function Detach(source : any, node : Node)
	local Slot = FindSource(node, source)

	if Slot == nil then
		return
	end

	local Back = node[Slot + 1]
	local List = Dependents[source]

	if List ~= nil and Back ~= nil then
		local LastIndex = #List
		local Last = List[LastIndex]

		if Back ~= LastIndex and Last ~= nil then
			List[Back] = Last

			local LastSlot = FindSource(Last, source)

			if LastSlot ~= nil then
				Last[LastSlot + 1] = Back
			end
		end

		List[LastIndex] = nil

		if LastIndex == 1 then
			Dependents[source] = nil
		end
	end

	ForgetPair(node, source)
end

-- Rank only goes up. A dirty node is requeued, and its readers rise with it.
-- RankStack is one table for every call. SetRank finishes before anything else subscribes.
local function SetRank(node : Node, rank : number)
	local Flags = node[FLAGS]

	if bit32.band(Flags, DESTROYED) ~= 0 or node[RANK] >= rank or RankStack[node] then
		return
	end

	RankStack[node] = true
	node[RANK] = rank

	local Public = node[PUBLIC]

	if Public ~= nil then
		Ranks[Public] = rank
	end

	if bit32.band(Flags, DIRTY) ~= 0 and bit32.band(Flags, EVALUATING) == 0 then
		Enqueue(node)
	end

	local List = if Public ~= nil then Dependents[Public] else nil

	if List ~= nil then
		local NextRank = rank + 1

		for index = 1, #List do
			SetRank(List[index], NextRank)
		end
	end

	RankStack[node] = nil
end

-- Drive clears this if a pull throws. Push and pop are the same node, so the top is enough.
local function ResetActive()
	for index = ActiveCount, 1, -1 do
		local Node = Active[index]

		Node[FLAGS] = bit32.band(Node[FLAGS], bit32.bnot(EVALUATING))
		Active[index] = nil
	end

	ActiveCount = 0
end

function Graph.PushActive(node : Node)
	ActiveCount += 1
	Active[ActiveCount] = node
end

function Graph.PopActive(node : Node)
	if ActiveCount > 0 and Active[ActiveCount] == node then
		Active[ActiveCount] = nil
		ActiveCount -= 1
	end
end

-- The active segment is full. Run this pull as the next coroutine, then continue the parent.
local function DriveSegment(evaluate : () -> ())
	if IsDriving then
		coroutine.yield(evaluate)
		return
	end

	IsDriving = true

	local ParentDepth = Depth

	Depth = 0

	local Current = coroutine.create(evaluate)
	local Waiting : {thread} = {}
	local SavedDepth : {number} = {}
	local WaitingCount = 0

	while true do
		local IsSuccess, Request = coroutine.resume(Current)

		if not IsSuccess then
			IsDriving = false
			Depth = ParentDepth
			error(Request, 0)
		end

		if coroutine.status(Current) == "dead" then
			if WaitingCount == 0 then
				break
			end

			Depth = SavedDepth[WaitingCount]
			Current = Waiting[WaitingCount]
			Waiting[WaitingCount] = nil
			SavedDepth[WaitingCount] = nil
			WaitingCount -= 1
		else
			WaitingCount += 1
			Waiting[WaitingCount] = Current
			SavedDepth[WaitingCount] = Depth
			Depth = 0
			Current = coroutine.create(Request)
		end
	end

	IsDriving = false
	Depth = ParentDepth
end

local function DriveInner(evaluate : () -> ())
	if Depth >= SEGMENT then
		DriveSegment(evaluate)
		return
	end

	Depth += 1
	evaluate()
	Depth -= 1
end

-- Not native: a full segment yields, and a yield cannot cross a native frame.
function Graph.Drive(evaluate : () -> ())
	if Depth > 0 or IsDriving then
		DriveInner(evaluate)
		return
	end

	local IsSuccess, Request = pcall(DriveInner, evaluate)

	if not IsSuccess then
		Depth = 0
		IsDriving = false
		ResetActive()
		error(Request, 0)
	end
end

-- Runs dirty nodes from low rank to high. Work past this span runs on the next pass.
@native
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

				if
					QueuedNode ~= nil
					and bit32.band(QueuedNode[FLAGS], DIRTY) ~= 0
					and bit32.band(QueuedNode[FLAGS], DESTROYED) == 0
					and QueuedNode[RANK] == rank
				then
					QueuedNode[FLAGS] = bit32.band(QueuedNode[FLAGS], bit32.bnot(DIRTY))
					QueuedNode[EVALUATE]()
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
	local Public = node[PUBLIC]

	if Public == nil then
		return false
	end

	local List = Dependents[Public]

	if List == nil then
		return true
	end

	for index = 1, #List do
		local Dependent = List[index]
		local Flags = Dependent[FLAGS]

		if bit32.band(Flags, DESTROYED) ~= 0 then
			continue
		end

		-- A listener is still clean, or a computed has not been marked yet.
		if Dependent[PUBLIC] == nil or bit32.band(Flags, DIRTY) == 0 then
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

function Graph.CreateNode() : Node
	local Node : Node = {}

	Node[RANK] = 1
	Node[FLAGS] = 0
	Node[NSRC] = SRC1

	return Node
end

function Graph.SetEvaluate(node : Node, evaluate : () -> ())
	node[EVALUATE] = evaluate
end

function Graph.IsDestroyed(node : Node) : boolean
	return bit32.band(node[FLAGS], DESTROYED) ~= 0
end

function Graph.IsEvaluating(node : Node) : boolean
	return bit32.band(node[FLAGS], EVALUATING) ~= 0
end

function Graph.IsDirty(node : Node) : boolean
	return bit32.band(node[FLAGS], DIRTY) ~= 0
end

function Graph.SetEvaluating(node : Node, isEvaluating : boolean)
	if isEvaluating then
		node[FLAGS] = bit32.bor(node[FLAGS], EVALUATING)
	else
		node[FLAGS] = bit32.band(node[FLAGS], bit32.bnot(EVALUATING))
	end
end

function Graph.SetDirty(node : Node, isDirty : boolean)
	if isDirty then
		node[FLAGS] = bit32.bor(node[FLAGS], DIRTY)
	else
		node[FLAGS] = bit32.band(node[FLAGS], bit32.bnot(DIRTY))
	end
end

-- Queues the node once. Flush waits while Notify, Flush, or a batch is open.
@native
function Graph.MarkDirty(node : Node)
	local Flags = node[FLAGS]

	if bit32.band(Flags, DESTROYED + EVALUATING + DIRTY) ~= 0 then
		return
	end

	node[FLAGS] = bit32.bor(Flags, DIRTY)

	if ShouldDefer(node) then
		return
	end

	Queue(node)
end

-- Marks each direct dependent, then flushes from the outermost call.
@native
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
	node[PUBLIC] = public
	Ranks[public] = node[RANK]
end

-- Links the read, and lifts this node to one rank above the source.
function Graph.Subscribe(source : any, node : Node)
	if FindSource(node, source) ~= nil then
		return
	end

	local List = Dependents[source]

	if List == nil then
		List = {}
		Dependents[source] = List
	end

	local Index = #List + 1
	local Slot = node[NSRC]

	List[Index] = node
	node[Slot] = source
	node[Slot + 1] = Index
	node[NSRC] = Slot + 2

	local SourceRank = Ranks[source] or 0

	if node[RANK] < SourceRank + 1 then
		SetRank(node, SourceRank + 1)
	end

	-- A listener subscribed after the write still needs the pending value.
	if typeof(source) == "table" then
		local SourceNode = rawget(source, "__SEAM_NODE")

		if
			SourceNode ~= nil
			and bit32.band(SourceNode[FLAGS], DIRTY) ~= 0
			and bit32.band(SourceNode[FLAGS], EVALUATING) == 0
			and not ShouldDefer(SourceNode)
		then
			Queue(SourceNode)
		end
	end
end

function Graph.Unsubscribe(source : any, node : Node)
	Detach(source, node)
end

-- An effect on the same queue. It has no public object, so nothing reads it.
function Graph.Listen(source : any, callback : () -> ())
	local Listener = Graph.CreateNode()

	local function Evaluate()
		local Flags = Listener[FLAGS]

		if bit32.band(Flags, DESTROYED) ~= 0 or bit32.band(Flags, EVALUATING) ~= 0 then
			return
		end

		-- A write inside the callback notifies this node. MarkDirty skips a node
		-- that is evaluating, so the flush does not run the same listener again.
		Listener[FLAGS] = bit32.bor(Flags, EVALUATING)
		callback()
		Listener[FLAGS] = bit32.band(Listener[FLAGS], bit32.bnot(EVALUATING))
	end

	Graph.SetEvaluate(Listener, Evaluate)
	Graph.Subscribe(source, Listener)

	local Connection = {
		Connected = true,
	}

	function Connection:Disconnect()
		if not self.Connected then
			return
		end

		self.Connected = false
		Listener[FLAGS] = bit32.bor(Listener[FLAGS], DESTROYED)
		Graph.Unsubscribe(source, Listener)
	end

	return Connection
end

-- Unlinks this node from its sources and its readers. Readers stay alive.
function Graph.DestroyNode(node : Node)
	node[FLAGS] = bit32.bor(node[FLAGS], DESTROYED)

	local Stale = {}
	local StaleCount = 0
	local Limit = node[NSRC]

	for slot = SRC1, Limit - 1, 2 do
		StaleCount += 1
		Stale[StaleCount] = node[slot]
	end

	for index = 1, StaleCount do
		Detach(Stale[index], node)
	end

	local Public = node[PUBLIC]

	if Public == nil then
		return
	end

	local List = Dependents[Public]

	if List ~= nil then
		for index = 1, #List do
			ForgetPair(List[index], Public)
		end
	end

	Dependents[Public] = nil
	Ranks[Public] = nil
end

Batch.SetGraphFlush(Graph.Flush)

return Graph
