-- Imports
local Modules = script.Parent
local Utilities = script.Parent.Parent.Constructors.Utilities
local Graph = require(Modules.Graph)
local IsState = require(Utilities.IsState)

-- Constants
local SourceOrigin = Graph.SourceOrigin
local NextSourceSlot = Graph.NextSourceSlot

local function ReadState(thisValue)
	local Pull = rawget(thisValue, "__SEAM_PULL")

	if Pull ~= nil then
		return Pull()
	end

	-- Value always has __SEAM_LOCKED. A stored nil is an absent key, so rawget returns nil.
	if rawget(thisValue, "__SEAM_LOCKED") ~= nil then
		return rawget(thisValue, "__SEAM_VALUE")
	end

	return thisValue.Value
end

return function(node)
	local ReadSlot = SourceOrigin
	local IsStable = true
	local DivergeSlot = SourceOrigin
	local PendingBase = SourceOrigin
	local PendingCount = 0

	local function ReadEarlier(source, limitSlot : number) : boolean
		for slot = SourceOrigin, limitSlot - 2, 2 do
			if node[slot] == source then
				return true
			end
		end

		return false
	end

	local function AlreadyPending(source) : boolean
		for index = 0, PendingCount - 1 do
			if node[PendingBase + index] == source then
				return true
			end
		end

		return false
	end

	local function Use(thisValue : any)
		if IsState(thisValue) then
			if IsStable then
				if node[ReadSlot] == thisValue then
					ReadSlot += 2
					return ReadState(thisValue)
				end

				-- A second read of a source already seen this run does not move the cursor.
				if ReadEarlier(thisValue, ReadSlot) then
					return ReadState(thisValue)
				end

				IsStable = false
				DivergeSlot = ReadSlot
				PendingBase = node[NextSourceSlot]
				PendingCount = 0
			elseif ReadEarlier(thisValue, DivergeSlot) or AlreadyPending(thisValue) then
				return ReadState(thisValue)
			end

			node[PendingBase + PendingCount] = thisValue
			PendingCount += 1
			return ReadState(thisValue)
		end

		return thisValue
	end

	-- The matching prefix stays linked. The pending reads are the new tail.
	-- Anything still linked and not in that list is dropped, then pairs are
	-- rewritten in read order so the next run can compare by slot.
	local function Reconcile()
		local Desired = {}
		local DesiredCount = 0

		for slot = SourceOrigin, DivergeSlot - 2, 2 do
			DesiredCount += 1
			Desired[DesiredCount] = node[slot]
		end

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

	local function Start()
		ReadSlot = SourceOrigin
		IsStable = true
		PendingCount = 0
	end

	local function Commit()
		if IsStable and ReadSlot == node[NextSourceSlot] then
			return
		end

		if IsStable then
			DivergeSlot = ReadSlot
			PendingBase = node[NextSourceSlot]
			PendingCount = 0
		end

		Reconcile()
	end

	return Use, Start, Commit
end
