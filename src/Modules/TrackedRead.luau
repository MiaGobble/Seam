-- Imports
local Modules = script.Parent
local Utilities = script.Parent.Parent.Constructors.Utilities
local Graph = require(Modules.Graph)
local IsState = require(Utilities.IsState)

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
	local Deps = {}
	local ReadCount = 0
	local ReadIndex = 0
	local IsStable = true
	local Generation = 0
	local SeenAt : {[any] : number} = {}

	local function Use(thisValue : any)
		if IsState(thisValue) then
			local NextIndex = ReadIndex + 1

			if Deps[NextIndex] ~= thisValue then
				IsStable = false
				Deps[NextIndex] = thisValue

				if node.Sources[thisValue] ~= true then
					Graph.Subscribe(thisValue, node)
				end
			end

			ReadIndex = NextIndex
			return ReadState(thisValue)
		end

		return thisValue
	end

	local function Reconcile(readIndex : number)
		Generation += 1

		for index = 1, readIndex do
			SeenAt[Deps[index]] = Generation
		end

		local Stale = nil

		for source in node.Sources do
			if SeenAt[source] ~= Generation then
				if Stale == nil then
					Stale = {}
				end

				table.insert(Stale, source)
			end
		end

		if Stale ~= nil then
			for _, source in Stale do
				Graph.Unsubscribe(source, node)
				SeenAt[source] = nil
			end
		end

		for index = readIndex + 1, ReadCount do
			Deps[index] = nil
		end

		ReadCount = readIndex
	end

	local function Start()
		ReadIndex = 0
		IsStable = true
	end

	local function Commit()
		if not IsStable or ReadIndex ~= ReadCount then
			Reconcile(ReadIndex)
		end
	end

	return Use, Start, Commit
end
