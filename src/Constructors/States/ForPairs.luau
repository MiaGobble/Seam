-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local Memory = Constructors.Memory
local Bucket = require(Modules.Bucket)
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)
local Descriptions = require(Modules.Descriptions)
local Computed = require(script.Parent.Computed)
local Scope = require(Memory.Scope)
local Types = require(Modules.Types)

-- Without isEqual, entries compare by ==. A missing entry is never equal to a present one.
local function IsEntryChanged(oldValue : any, newValue : any, isEqual : ((oldValue : any, newValue : any) -> boolean)?) : boolean
	if isEqual == nil or oldValue == nil or newValue == nil then
		return oldValue ~= newValue
	end

	return not isEqual(oldValue, newValue)
end

local function DestroyEntryScope(entryScopes : {[any] : any}, index : any)
	local EntryScope = entryScopes[index]

	if EntryScope == nil then
		return
	end

	entryScopes[index] = nil
	EntryScope:Destroy()
end

-- Rebuilds one entry in a fresh inner scope, after cleaning up the scope of the entry it replaces
local function BuildEntry(entryScopes : {[any] : any}, entriesScope : any, callback : (...any) -> any, use : (any) -> any, index : any, value : any) : any
	DestroyEntryScope(entryScopes, index)
	entryScopes[index] = entriesScope:InnerScope()

	return callback(use, index, value, entryScopes[index])
end

local function ForPairs(trackedValue : any, callback : (use : (any) -> any, index : any, value : any, entryScope : any) -> any, isEqual : ((oldValue : any, newValue : any) -> boolean)?, scope : any?) : Types.ForPairsInstance<any>
	local LastValues = {}
	local OutputtedValues = {}
	local EntryScopes = {}

	-- Each entry gets an inner scope, destroyed when the entry is removed or rebuilt.
	-- Made through a scope, entries inherit its constructors and that scope cleans them up.
	local EntriesScope = if scope ~= nil then scope:InnerScope() else Scope({})

	-- ForPairs is literally just Computed behind the scenes, with the exception that it checks for key differences
	local ActiveComputation : any = Computed(function(use : (any) -> any)
		local ThisTable = use(trackedValue)
		local ThisOutput = {}

		if typeof(ThisTable) ~= "table" then
			error(`ForPairs needs a table value to work\n{CreateDeepTraceback()}`)
		end

		for index, newValue in ThisTable do
			if IsEntryChanged(LastValues[index], newValue, isEqual) then
				LastValues[index] = newValue
				ThisOutput[index] = BuildEntry(EntryScopes, EntriesScope, callback, use, index, newValue)
			end
		end

		for index, lastValue in LastValues do
			if IsEntryChanged(lastValue, ThisTable[index], isEqual) then
				LastValues[index] = ThisTable[index]

				if ThisTable[index] then
					ThisOutput[index] = BuildEntry(EntryScopes, EntriesScope, callback, use, index, ThisTable[index])
				else
					DestroyEntryScope(EntryScopes, index)
				end
			elseif not ThisOutput[index] then
				ThisOutput[index] = OutputtedValues[index]
			end
		end

		OutputtedValues = ThisOutput

		return ThisOutput
	end)

	-- Without a scope to clean them up, the entries go when ForPairs is destroyed
	if scope == nil then
		ActiveComputation.__SEAM_BUCKET = Bucket.new()
		ActiveComputation.__SEAM_BUCKET:Add(EntriesScope)
	end

	return ActiveComputation
end

return Descriptions.Describe(ForPairs, {
	Scoping = "Allowed",

	-- Made through a scope, each entry gets an inner scope of it
	CallInScope = function(scope : any, trackedValue : any, callback : any, isEqual : any)
		return ForPairs(trackedValue, callback, isEqual, scope)
	end,
})
