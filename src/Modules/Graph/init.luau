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
export type Node = {
	-- Every node
	Rank : number, -- One more than the highest rank it reads. Sources without a Rank count as 0
	IsDirty : boolean,
	IsEvaluating : boolean,
	IsDestroyed : boolean,
	Update : (Node) -> (), -- Called by Flush and Pull when the node is dirty
	Callback : any,
	Get : ((Node) -> any)?, -- A node that can be read waits for a read while nothing listens to it

	-- Links (see Edges). The array part holds (source, index in that source's Dependents) pairs, in read order
	Dependents : {Node}?, -- The nodes that read this one. nil when there are none
	[number] : any,

	-- Read tracking (see Tracking)
	ReadIndex : number,
	IsReadStable : boolean,
}

-- Imports
local Batch = require(script.Parent.Batch)
local Scheduler = require(script.Scheduler)
local Edges = require(script.Edges)
local Tracking = require(script.Tracking)
local Pull = require(script.Pull)

Graph.Notify = Scheduler.Notify
Graph.Flush = Scheduler.Flush
Graph.Evaluate = Tracking.Evaluate
Graph.Commit = Tracking.Commit
Graph.Pull = Pull.Run

local function UpdateListener(node : any)
	if node.IsDestroyed or node.IsEvaluating then
		return
	end

	-- A write inside the callback cannot queue this listener again in the same flush.
	node.IsEvaluating = true
	node.Callback()
	node.IsEvaluating = false
end

local function DisconnectListener(node : any)
	if not node.Connected then
		return
	end

	node.Connected = false
	node.IsDestroyed = true
	Edges.Unsubscribe(node.Source, node)
end

-- Adds the graph fields to a new state table and returns it.
function Graph.InitNode(node : any, update : (any) -> (), callback : any) : Node
	node.Rank = 1
	node.IsDirty = false
	node.IsEvaluating = false
	node.IsDestroyed = false
	node.Update = update
	node.Callback = callback
	node.ReadIndex = 1
	node.IsReadStable = true

	return node
end

-- Runs the callback after every change to source, in the same flush.
-- The returned node doubles as the connection: it has Connected and Disconnect, like an RBXScriptConnection.
function Graph.Listen(source : any, callback : () -> ())
	local Listener = Graph.InitNode({
		Connected = true,
		Source = source,
		Disconnect = DisconnectListener,
	}, UpdateListener, callback)

	Edges.Subscribe(source, Listener)

	return Listener
end

-- Unlinks the node from what it reads and from what reads it. Its readers stay alive.
function Graph.DestroyNode(node : any)
	node.IsDestroyed = true

	-- Each Unsubscribe removes the last pair.
	for index = #node - 1, 1, -2 do
		Edges.Unsubscribe(node[index], node)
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

Batch.SetGraphFlush(Scheduler.Flush)

return Graph
