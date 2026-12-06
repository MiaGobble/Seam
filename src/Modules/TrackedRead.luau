-- Imports
local Modules = script.Parent
local Utilities = script.Parent.Parent.Constructors.Utilities
local Graph = require(Modules.Graph)
local IsState = require(Utilities.IsState)

-- Constants
local SourceOrigin = Graph.SourceOrigin
local NextSourceSlot = Graph.NextSourceSlot
local ReadSlot = Graph.ReadSlot
local DivergeSlot = Graph.DivergeSlot
local PendingBaseSlot = Graph.PendingBaseSlot
local PendingCountSlot = Graph.PendingCountSlot
local StableSlot = Graph.StableSlot

-- Variables
local ActiveNode = nil

local TrackedRead = {}

local function ReadState(thisValue)
	local Pull = rawget(thisValue, "__SEAM_PULL")

	if Pull ~= nil then
		return Pull(thisValue)
	end

	-- Value always has __SEAM_LOCKED. A stored nil is an absent key, so rawget returns nil.
	if rawget(thisValue, "__SEAM_LOCKED") ~= nil then
		return rawget(thisValue, "__SEAM_VALUE")
	end

	return thisValue.Value
end

local function ReadEarlier(node, source, limitSlot : number) : boolean
	for slot = SourceOrigin, limitSlot - 2, 2 do
		if node[slot] == source then
			return true
		end
	end

	return false
end

local function AlreadyPending(node, source, count : number) : boolean
	local Base = node[PendingBaseSlot]

	for index = 0, count - 1 do
		if node[Base + index] == source then
			return true
		end
	end

	return false
end

function TrackedRead.Use(thisValue : any)
	if IsState(thisValue) then
		local Node = ActiveNode

		if Node[StableSlot] then
			local Cursor = Node[ReadSlot]

			if Node[Cursor] == thisValue then
				Node[ReadSlot] = Cursor + 2
				return ReadState(thisValue)
			end

			-- A second read of a source already seen this run does not move the cursor.
			if ReadEarlier(Node, thisValue, Cursor) then
				return ReadState(thisValue)
			end

			Node[StableSlot] = false
			Node[DivergeSlot] = Cursor
			Node[PendingBaseSlot] = Node[NextSourceSlot]
			Node[PendingCountSlot] = 0
		elseif
			ReadEarlier(Node, thisValue, Node[DivergeSlot])
			or AlreadyPending(Node, thisValue, Node[PendingCountSlot])
		then
			return ReadState(thisValue)
		end

		local Count = Node[PendingCountSlot]

		Node[Node[PendingBaseSlot] + Count] = thisValue
		Node[PendingCountSlot] = Count + 1
		return ReadState(thisValue)
	end

	return thisValue
end

-- The matching prefix stays linked. The pending reads are the new tail.
-- Anything still linked and not in that list is dropped, then pairs are
-- rewritten in read order so the next run can compare by slot.
local function Reconcile(node)
	local Desired = {}
	local DesiredCount = 0

	for slot = SourceOrigin, node[DivergeSlot] - 2, 2 do
		DesiredCount += 1
		Desired[DesiredCount] = node[slot]
	end

	local PendingCount = node[PendingCountSlot]
	local PendingBase = node[PendingBaseSlot]

	for index = 0, PendingCount - 1 do
		local Source = node[PendingBase + index]

		node[PendingBase + index] = nil

		local Seen = false

		for cursor = 1, DesiredCount do
			if Desired[cursor] == Source then
				Seen = true
				break
			end
		end

		if not Seen then
			DesiredCount += 1
			Desired[DesiredCount] = Source
		end
	end

	local Slot = SourceOrigin

	while Slot < node[NextSourceSlot] do
		local Source = node[Slot]
		local Keep = false

		for cursor = 1, DesiredCount do
			if Desired[cursor] == Source then
				Keep = true
				break
			end
		end

		if Keep then
			Slot += 2
		else
			Graph.Unsubscribe(Source, node)
		end
	end

	for cursor = 1, DesiredCount do
		local Source = Desired[cursor]
		local Found = nil
		local Limit = node[NextSourceSlot]

		for candidate = SourceOrigin, Limit - 1, 2 do
			if node[candidate] == Source then
				Found = candidate
				break
			end
		end

		if Found == nil then
			Graph.Subscribe(Source, node)
			Found = node[NextSourceSlot] - 2
		end

		local Target = SourceOrigin + (cursor - 1) * 2

		if Found ~= Target then
			node[Found], node[Target] = node[Target], node[Found]
			node[Found + 1], node[Target + 1] = node[Target + 1], node[Found + 1]
		end
	end
end

function TrackedRead.Start(node)
	node[ReadSlot] = SourceOrigin
	node[StableSlot] = true
	node[PendingCountSlot] = 0
end

function TrackedRead.Call(node, callback)
	local Previous = ActiveNode

	ActiveNode = node

	local Result = callback(TrackedRead.Use)

	ActiveNode = Previous
	return Result
end

function TrackedRead.Commit(node)
	if node[StableSlot] and node[ReadSlot] == node[NextSourceSlot] then
		return
	end

	if node[StableSlot] then
		node[DivergeSlot] = node[ReadSlot]
		node[PendingBaseSlot] = node[NextSourceSlot]
		node[PendingCountSlot] = 0
	end

	Reconcile(node)
end

return TrackedRead
