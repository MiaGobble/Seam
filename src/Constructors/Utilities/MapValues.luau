-- Imports
local Constructors = script.Parent.Parent
local Modules = Constructors.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local IsState = require(script.Parent.IsState)
local Types = require(Modules.Types)
local Value = require(Constructors.States.Value)

-- Entries that are already states are kept, and stay with whoever made them
local function MapValues(userdata : {[any] : any}, scope : any?) : {[any] : Types.ValueInstance<any>}
	if IsState(userdata) then
		error("MapValues needs a plain table, got a state. Use ForPairs to follow a state's table")
	elseif typeof(userdata) ~= "table" then
		error(`MapValues needs a table to work, got {typeof(userdata)}`)
	end

	local MappedValues = {}

	for index, value in userdata do
		if IsState(value) then
			MappedValues[index] = value
			continue
		end

		local NewValue = Value(value)
		MappedValues[index] = NewValue

		if scope ~= nil then
			scope:AddObject(NewValue)
		end
	end

	return MappedValues
end

return Descriptions.Describe(function(userdata : {[any] : any})
	return MapValues(userdata)
end, {
	Scoping = "Allowed",
	IsSelfTracked = true,

	CallInScope = function(scope : any, userdata : {[any] : any})
		return MapValues(userdata, scope)
	end,
})
