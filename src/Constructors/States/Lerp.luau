-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Computed = require(script.Parent.Computed)
local Types = require(Modules.Types)
local ValuePacker = require(Modules.ValuePacker)

local function LerpValue(alpha : number, min : any, max : any) : any
	-- Exact at both ends, since some types lose a little precision when they are blended
	if alpha == 0 then
		return min
	elseif alpha == 1 then
		return max
	end

	local ValueType = typeof(min)

	if ValueType == "number" then
		return min + (max - min) * alpha
	elseif ValueType == "CFrame" then
		return min:Lerp(max, alpha)
	end

	local UnpackedMin = ValuePacker.UnpackValue(min, ValueType)
	local UnpackedMax = ValuePacker.UnpackValue(max, ValueType)

	-- A type that can't be blended, such as a string, switches halfway
	if next(UnpackedMin) == nil then
		return if alpha < 0.5 then min else max
	end

	local UnpackedValue = {}

	for index, minElement in UnpackedMin do
		UnpackedValue[index] = minElement + (UnpackedMax[index] - minElement) * alpha
	end

	return ValuePacker.PackValue(UnpackedValue, ValueType)
end

-- Not clamped, so a spring that goes past 0 or 1 carries over
return Descriptions.Describe(function(state : any, min : any, max : any) : Types.LerpInstance<any>
	local ActiveLerp : any = Computed(function(use : (any) -> any)
		local Alpha = use(state)
		local Min = use(min)
		local Max = use(max)

		if typeof(Alpha) ~= "number" then
			error(`Lerp needs a number state to work, got {typeof(Alpha)}`)
		elseif typeof(Min) ~= typeof(Max) then
			error(`Lerp min and max must be the same type, got {typeof(Min)} and {typeof(Max)}`)
		end

		return LerpValue(Alpha, Min, Max)
	end)

	ActiveLerp.__SEAM_OBJECT = "Lerp"

	return ActiveLerp
end, {Scoping = "Allowed"})
