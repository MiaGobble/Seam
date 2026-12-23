--[[
	Graph is the update loop for Seam state.

	How an update flows

	1. A state changes and calls Graph.Notify(state).        (Scheduler)
	2. Every reader of that state is marked dirty and queued
	   by rank. Flush runs the queue from the lowest rank up,
	   so a node only runs after everything it reads.         (Scheduler)
	3. A running node evaluates its callback. The states it
	   reads through use() become its sources.                (Tracking, Edges)
	4. A computed whose value changed calls Notify itself,
	   which continues the flow from step 1.                  (Computed)

	A computed nobody is listening to is marked dirty and left there. It
	runs when something reads it, through Pull.

	With DeferUpdates on, step 1 only marks and queues. One flush runs once
	the current code finishes. Reads still give the latest value.

	The node is the state

	There is no separate node object. A computed, an effect, or a listener
	is a node, and its graph fields sit on the same table as its methods.
	A plain source such as a Value only gains a Dependents list once
	something reads it.

	To make a new kind of state readable by use(), set __SEAM_STATE = true
	and a Get method on it, and call Graph.Notify(state) after a write that
	changed its value.
]]

local Graph = {}

-- Types
-- Clean: up to date. Dirty: a source changed, so it runs again. Evaluating: its callback is running.
-- Destroyed: unlinked for good.
export type Status = "Clean" | "Dirty" | "Evaluating" | "Destroyed"

export type Node = {
	-- Every node
	Rank : number, -- One more than the highest rank it reads. Sources without a Rank count as 0
	Status : Status,
	Update : (Node) -> (), -- Called by Flush and Pull when the node is dirty
	Callback : any,
	Get : ((Node) -> any)?, -- A node that can be read waits for a read while nothing listens to it

	-- Links (see Edges). The array part holds (source, index in that source's Dependents) pairs, in read order
	Dependents : {Node}?, -- The nodes that read this one. nil when there are none
	[number] : any,

	-- Read tracking (see Tracking). Set by the first Evaluate
	ReadIndex : number?,
	IsReadStable : boolean?,

	-- Set by Seam.Immediate. Plain sources can have it too
	IsImmediate : boolean?,
}

-- Imports
local Batch = require(script.Parent.Batch)
local Scheduler = require(script.Scheduler)
local Edges = require(script.Edges)
local Tracking = require(script.Tracking)
local Pull = require(script.Pull)

-- Variables
local ListenerTemplate : Node -- Set at the bottom, because it needs the functions

Graph.Notify = Scheduler.Notify
Graph.Flush = Scheduler.Flush
Graph.Evaluate = Tracking.Evaluate
Graph.Commit = Tracking.Commit
Graph.Pull = Pull.Run
Graph.Refresh = Pull.Refresh
Graph.Hold = Scheduler.Hold
Graph.SetImmediate = Edges.SetImmediate

local function UpdateListener(node : any)
	if node.Status == "Destroyed" or node.Status == "Evaluating" then
		return
	end

	-- A write inside the callback cannot queue this listener again in the same flush.
	node.Status = "Evaluating"
	node.Callback()

	if node.Status == "Evaluating" then
		node.Status = "Clean"
	end
end

local function DisconnectListener(node : any)
	if not node.Connected then
		return
	end

	node.Connected = false
	Graph.DestroyNode(node)
end

-- Adds the graph fields to a state's fields. Build it once per kind of node, then table.clone it for each
-- new node and set Callback: a clone is one allocation with room for every field.
function Graph.CreateTemplate(fields : any, update : (any) -> ()) : Node
	fields.Rank = 1
	fields.Status = "Clean"
	fields.Update = update
	fields.Callback = false

	return fields
end

local function CaptureEvaluation() : (any, number, number)
	local Reader, EvaluatingCount = Tracking.Capture()

	return Reader, EvaluatingCount, Pull.CurrentDepth
end

local function RestoreEvaluation(reader : any, evaluatingCount : number, depth : number)
	Tracking.Restore(reader, evaluatingCount)
	Pull.CurrentDepth = depth
end

-- Runs a new node for the first time. An error goes to whoever is creating it.
function Graph.RunFirst(node : any)
	local Reader, EvaluatingCount, Depth = CaptureEvaluation()
	local IsSuccess, ErrorMessage = pcall(node.Update, node)

	if not IsSuccess then
		RestoreEvaluation(Reader, EvaluatingCount, Depth)
		error(ErrorMessage, 0)
	end
end

-- Runs the callback after every change to source, in the same flush.
-- The returned node doubles as the connection: it has Connected and Disconnect, like an RBXScriptConnection.
function Graph.Listen(source : any, callback : () -> ()) : any
	local Listener = table.clone(ListenerTemplate) :: any

	Listener.Callback = callback
	Edges.Subscribe(source, Listener)

	return Listener
end

-- Unlinks the node from what it reads and from what reads it. Its readers stay alive.
function Graph.DestroyNode(node : any)
	node.Status = "Destroyed"

	-- Each Unsubscribe removes the last pair.
	for index = #node - 1, 1, -2 do
		Edges.Unsubscribe(node, index)
	end

	local Dependents = node.Dependents

	if Dependents == nil then
		return
	end

	for _, dependent in Dependents do
		Edges.ForgetSource(dependent, node)
	end

	node.Dependents = nil
end

ListenerTemplate = Graph.CreateTemplate({
	Connected = true,
	Disconnect = DisconnectListener,
}, UpdateListener)

Scheduler.SetEvaluationState(CaptureEvaluation, RestoreEvaluation)
Batch.SetGraphFlush(Scheduler.RequestFlush)

return Graph
