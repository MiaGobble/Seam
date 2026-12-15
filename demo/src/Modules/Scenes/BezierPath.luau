local BezierPath = {}

-- Constants
const TRAIL_DOTS = 28
const DOT_SIZE = 6
const HANDLE_SIZE = 16
const TRAVELER_SIZE = 40
const ORIGIN = Vector2.new(0.14, 0.62)
const TARGET = Vector2.new(0.86, 0.62)
const MIDPOINTS = {
	Vector2.new(0.5, 0.02),
	Vector2.new(0.2, 0.1),
	Vector2.new(0.8, 0.9),
	Vector2.new(0.5, 0.02),
}
const TRAVEL_INFO = TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
const TRAVEL_TIME = 2

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Modules = script.Parent.Parent
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local Timeline = require(Modules.Timeline)

BezierPath.Title = "Curves that react"
BezierPath.Features = {"Bezier", "Spring", "Tween", "Computed"}
BezierPath.Code = [[
local Alpha = Scope:Tween(Scope:Value(0), TweenInfo.new(1.8))
local Midpoint = Scope:Spring(Vector2.new(0.5, 0.02), 6, 0.6)

-- Every input can be a state, so the curve
-- reshapes itself while things move along it
local Curve = Scope:Bezier(Alpha, ORIGIN, Midpoint, TARGET)

Scope:New("Frame", {
	Position = Scope:Computed(function(use)
		local Point = use(Curve)
		return UDim2.fromScale(Point.X, Point.Y)
	end),
})

Alpha:SetTarget(1)
Midpoint:SetTarget(Vector2.new(0.8, 0.9))
]]

local function ToUDim2(point : Vector2)
	return UDim2.fromScale(point.X, point.Y)
end

local function CreatePointFrame(scope : any, parent : Frame, name : string, point : any, size : number, color : Color3)
	return scope:New("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = parent,

		Position = scope:Computed(function(use)
			return ToUDim2(use(point))
		end),
	})
end

function BezierPath.Play(scope : any, stage : Frame)
	local Midpoint = scope:Spring(MIDPOINTS[1], 6, 0.6)
	local Alpha = scope:Tween(scope:Value(0), TRAVEL_INFO)

	-- Keeps the curve clear of the caption at the bottom of the stage
	local Canvas = scope:New("Frame", {
		Name = "Canvas",
		Position = UDim2.fromScale(0, 0.06),
		Size = UDim2.fromScale(1, 0.62),
		BackgroundTransparency = 1,
		Parent = stage,
	})

	for index = 0, TRAIL_DOTS do
		local Dot = scope:Bezier(index / TRAIL_DOTS, ORIGIN, Midpoint, TARGET)

		CreatePointFrame(scope, Canvas, `Dot{index}`, Dot, DOT_SIZE, Palette.Muted)
	end

	CreatePointFrame(scope, Canvas, "Origin", scope:Value(ORIGIN), HANDLE_SIZE, Palette.Body)
	CreatePointFrame(scope, Canvas, "Midpoint", Midpoint, HANDLE_SIZE, Palette.Body)
	CreatePointFrame(scope, Canvas, "Target", scope:Value(TARGET), HANDLE_SIZE, Palette.Body)

	CreatePointFrame(
		scope,
		Canvas,
		"Traveler",
		scope:Bezier(Alpha, ORIGIN, Midpoint, TARGET),
		TRAVELER_SIZE,
		Palette.Heading
	)

	-- Reshape the curve, then send the traveler along it, alternating direction
	for index, midpoint in MIDPOINTS do
		Midpoint:SetTarget(midpoint)
		Timeline.Wait(0.8)
		Alpha:SetTarget(index % 2)
		Timeline.WaitExact(TRAVEL_TIME)
	end
end

return BezierPath
