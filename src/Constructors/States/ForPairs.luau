-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)
local Computed = require(script.Parent.Computed)

return function(trackedValue : any, callback : (use : (any) -> any, index : any, value : any) -> any)
	local LastValues = {}
	local OutputtedValues = {}

	-- ForPairs is literally just Computed behind the scenes, with the exception that it checks for key differences
	local ActiveComputation = Computed(function(use)
		local ThisTable = use(trackedValue)
		local ThisOutput = {}

		if typeof(ThisTable) ~= "table" then
			error(`ForPairs needs a table value to work\n{CreateDeepTraceback()}`)
		end

		for index, newValue in ThisTable do
			if LastValues[index] ~= newValue then
				LastValues[index] = newValue
				ThisOutput[index] = callback(use, index, newValue)
			end
		end

		for index, lastValue in LastValues do
			if ThisTable[index] ~= lastValue then
				LastValues[index] = ThisTable[index]

				if ThisTable[index] then
					ThisOutput[index] = callback(use, index, ThisTable[index])
				end
			elseif not ThisOutput[index] then
				ThisOutput[index] = OutputtedValues[index]
			end
		end

		OutputtedValues = ThisOutput

		return ThisOutput
	end)

	return ActiveComputation
end
