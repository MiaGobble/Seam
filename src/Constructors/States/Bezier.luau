-- Constants
const INPUT_NAMES = {"Alpha", "Origin", "Midpoint", "Target"}

-- Imports
local Constructors = script.Parent.Parent
local Utilities = Constructors.Utilities
local Modules = Constructors.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Computed = require(script.Parent.Computed)
local GetValue = require(Utilities.GetValue)
local Graph = require(Modules.Graph)
local Types = require(Modules.Types)
local ValuePacker = require(Modules.ValuePacker)

local function ClampAlpha(alphaValue : number) : number
	return math.clamp(alphaValue, 0, 1)
end

local function GetBezierNumber(alphaValue : number, originValue : number, midpointValue : number, targetValue : number) : number
	local InverseAlpha = 1 - alphaValue
	return (InverseAlpha * InverseAlpha * originValue) + (2 * InverseAlpha * alphaValue * midpointValue) + (alphaValue * alphaValue * targetValue)
end

local function GetBezierValue(alphaValue : number, originValue : any, midpointValue : any, targetValue : any, valueType : string) : any
	if valueType == "number" then
		return GetBezierNumber(alphaValue, originValue, midpointValue, targetValue)
	end

	local UnpackedOrigin = ValuePacker.UnpackValue(originValue, valueType)
	local UnpackedMidpoint = ValuePacker.UnpackValue(midpointValue, valueType)
	local UnpackedTarget = ValuePacker.UnpackValue(targetValue, valueType)

	if #UnpackedOrigin == 0 then
		if alphaValue <= 0 then
			return originValue
		elseif alphaValue >= 1 then
			return targetValue
		end

		return midpointValue
	end

	local UnpackedBezier = {}

	for index, originElement in UnpackedOrigin do
		UnpackedBezier[index] = GetBezierNumber(alphaValue, originElement, UnpackedMidpoint[index], UnpackedTarget[index])
	end

	return ValuePacker.PackValue(UnpackedBezier, valueType)
end

return Descriptions.Describe(function(alpha : any, origin : any, midpoint : any, target : any) : Types.BezierInstance<any>
	local ValueType = typeof(GetValue(origin))

	-- Each input is a constant or a state. The curve reads them through this source, so replacing one updates it.
	local Inputs = {Alpha = alpha, Origin = origin, Midpoint = midpoint, Target = target}
	local InputSource = {__SEAM_STATE = true}

	function InputSource.Get()
		return Inputs
	end

	local function AssertValidInput(name : string, value : any)
		if name == "Alpha" and typeof(value) ~= "number" then
			error("Bezier alpha must resolve to a number")
		elseif name ~= "Alpha" and typeof(value) ~= ValueType then
			error("Bezier origin, midpoint, and target must resolve to the same type")
		end
	end

	local function SetInputs(names : {string}, newInput : any)
		for _, name in names do
			AssertValidInput(name, GetValue(newInput))
			Inputs[name] = newInput
		end

		Graph.Notify(InputSource)
	end

	for _, name in INPUT_NAMES do
		AssertValidInput(name, GetValue(Inputs[name]))
	end

	-- The curve is a computed, with the inputs' getters and setters added
	local ActiveBezier : any = Computed(function(use : (any) -> any)
		local CurrentInputs = use(InputSource)
		local Values = {}

		for _, name in INPUT_NAMES do
			Values[name] = use(CurrentInputs[name])
			AssertValidInput(name, Values[name])
		end

		return GetBezierValue(ClampAlpha(Values.Alpha), Values.Origin, Values.Midpoint, Values.Target, ValueType)
	end)

	ActiveBezier.__SEAM_OBJECT = "Bezier"

	function ActiveBezier.GetAlpha() : any
		return Inputs.Alpha
	end

	function ActiveBezier.SetAlpha(_, newAlpha : any)
		SetInputs({"Alpha"}, newAlpha)
	end

	function ActiveBezier.GetOrigin() : any
		return Inputs.Origin
	end

	function ActiveBezier.SetOrigin(_, newOrigin : any)
		SetInputs({"Origin"}, newOrigin)
	end

	function ActiveBezier.GetMidpoint() : any
		return Inputs.Midpoint
	end

	function ActiveBezier.SetMidpoint(_, newMidpoint : any)
		SetInputs({"Midpoint"}, newMidpoint)
	end

	function ActiveBezier.GetTarget() : any
		return Inputs.Target
	end

	function ActiveBezier.SetTarget(_, newTarget : any)
		SetInputs({"Target"}, newTarget)
	end

	function ActiveBezier.Set(_, newValue : any)
		SetInputs({"Origin", "Midpoint", "Target"}, newValue)
	end

	return ActiveBezier
end, {Scoping = "Allowed"})
