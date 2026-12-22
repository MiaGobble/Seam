-- Imports
local Constructors = script.Parent.Parent
local Utilities = Constructors.Utilities
local Modules = Constructors.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Computed = require(script.Parent.Computed)
local Value = require(script.Parent.Value)
local GetValue = require(Utilities.GetValue)
local Graph = require(Modules.Graph)
local StateManager = require(Modules.StateManager)
local ValuePacker = require(Modules.ValuePacker)
local Bucket = require(Modules.Bucket)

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

return Descriptions.Describe(function(alpha : any, origin : any, midpoint : any, target : any)
	local BucketInstance = Bucket.new()
	local AlphaValue = Value(GetValue(alpha))
	local OriginValue = Value(GetValue(origin))
	local MidpointValue = Value(GetValue(midpoint))
	local TargetValue = Value(GetValue(target))
	local ValueType = typeof(OriginValue:Get())
	local ActiveValue : any

	local function BindInput(source : any, targetState : any)
		targetState:Set(GetValue(source))

		if typeof(source) == "table" and source.__SEAM_STATE == true then
			return Graph.Listen(source, function()
				targetState:Set(GetValue(source))
			end)
		end

		return nil
	end

	if typeof(AlphaValue:Get()) ~= "number" then
		error("Bezier alpha must resolve to a number")
	end

	if typeof(MidpointValue:Get()) ~= ValueType or typeof(TargetValue:Get()) ~= ValueType then
		error("Bezier origin, midpoint, and target must resolve to the same type")
	end

	local BoundInputConnections = {
		Alpha = BindInput(alpha, AlphaValue),
		Origin = BindInput(origin, OriginValue),
		Midpoint = BindInput(midpoint, MidpointValue),
		Target = BindInput(target, TargetValue),
	}

	local ComputedValue = Computed(function(use)
		local CurrentAlpha = use(AlphaValue)
		local CurrentOrigin = use(OriginValue)
		local CurrentMidpoint = use(MidpointValue)
		local CurrentTarget = use(TargetValue)

		if typeof(CurrentAlpha) ~= "number" then
			error("Bezier alpha must resolve to a number")
		end

		if typeof(CurrentOrigin) ~= ValueType or typeof(CurrentMidpoint) ~= ValueType or typeof(CurrentTarget) ~= ValueType then
			error("Bezier origin, midpoint, and target must resolve to the same type")
		end

		return GetBezierValue(ClampAlpha(CurrentAlpha), CurrentOrigin, CurrentMidpoint, CurrentTarget, ValueType)
	end)

	BucketInstance:Add(AlphaValue)
	BucketInstance:Add(OriginValue)
	BucketInstance:Add(MidpointValue)
	BucketInstance:Add(TargetValue)
	BucketInstance:Add(ComputedValue)

	local function RebindInput(key : string, source : any, targetState : any)
		local CurrentConnection = BoundInputConnections[key]

		if CurrentConnection ~= nil and CurrentConnection.Connected then
			CurrentConnection:Disconnect()
		end

		BoundInputConnections[key] = BindInput(source, targetState)
	end

	local function Get() : any
		return ComputedValue:Get()
	end

	local function Set(_, newValue : any)
		origin = newValue
		midpoint = newValue
		target = newValue
		RebindInput("Origin", newValue, OriginValue)
		RebindInput("Midpoint", newValue, MidpointValue)
		RebindInput("Target", newValue, TargetValue)
	end

	local function GetOrigin() : any
		return origin
	end

	local function SetOrigin(_, newOrigin : any)
		origin = newOrigin
		RebindInput("Origin", newOrigin, OriginValue)
	end

	local function GetMidpoint() : any
		return midpoint
	end

	local function SetMidpoint(_, newMidpoint : any)
		midpoint = newMidpoint
		RebindInput("Midpoint", newMidpoint, MidpointValue)
	end

	local function GetTarget() : any
		return target
	end

	local function SetTarget(_, newTarget : any)
		target = newTarget
		RebindInput("Target", newTarget, TargetValue)
	end

	local function GetAlpha() : any
		return alpha
	end

	local function SetAlpha(_, newAlpha : any)
		alpha = newAlpha
		RebindInput("Alpha", newAlpha, AlphaValue)
	end

	local function Destroy()
		for _, connection in BoundInputConnections do
			if connection ~= nil and connection.Connected then
				connection:Disconnect()
			end
		end

		table.clear(BoundInputConnections)
		BucketInstance:Destroy()
		BucketInstance = nil
	end

	ActiveValue = {
		__SEAM_STATE = true,
		__SEAM_OBJECT = "Bezier",
		__SEAM_BUCKET = BucketInstance,
		Get = Get,
		Set = Set,
		GetOrigin = GetOrigin,
		SetOrigin = SetOrigin,
		GetMidpoint = GetMidpoint,
		SetMidpoint = SetMidpoint,
		GetTarget = GetTarget,
		SetTarget = SetTarget,
		GetAlpha = GetAlpha,
		SetAlpha = SetAlpha,
		Bind = StateManager.Bind,
		OnAttached = StateManager.OnAttached,
		Destroy = Destroy,
	}

	BucketInstance:Add(Graph.Listen(ComputedValue, function()
		Graph.Notify(ActiveValue)
	end))

	return ActiveValue
end, {Scoping = "Allowed"})
