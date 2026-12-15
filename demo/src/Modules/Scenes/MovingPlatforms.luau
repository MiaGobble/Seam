local MovingPlatforms = {}

-- Constants
const PLATFORM_SIZE = Vector3.new(6, 1, 6)
const ORIGIN = Vector3.new(-20, 3, -10)
const TARGET = Vector3.new(20, 3, -10)
const MIDPOINTS = {
	Vector3.new(0, 26, -10),
	Vector3.new(-14, 30, -10),
	Vector3.new(14, 10, -10),
}
const TRAIL_DOTS = 18
const ELEVATOR_BASE = Vector3.new(-9, 1, 10)
const ELEVATOR_HEIGHT = 12
const FLOAT_BASE = Vector3.new(9, 6, 10)
const FLOAT_SPEED = 1.6
const FLOAT_HEIGHT = 2.5
const SPIN_SPEED = 0.6
const TRAVEL_INFO = TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
const TRAVEL_TIME = 2.4
const CYCLES = 3
const FOCUS = Vector3.new(0, 6, 0)
const INTRO_EYE = Vector3.new(0, 100, 120)
const EYE = Vector3.new(0, 42, 90)

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Modules = script.Parent.Parent
local Components = Modules.Components
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local Timeline = require(Modules.Timeline)
local World = require(Modules.World)
local Text = require(Components.Text)

MovingPlatforms.Title = "Moving platforms"
MovingPlatforms.Features = {"Bezier", "Spring", "Rendered", "Tween"}
MovingPlatforms.IsInWorld = true
MovingPlatforms.Code = [[
-- The same states that move UI move parts
local Alpha = Scope:Tween(Scope:Value(0), TweenInfo.new(2.2))
local Height = Scope:Spring(0, 10, 0.35)

Scope:New("Part", {
	Position = Scope:Bezier(Alpha, ORIGIN, MIDPOINT, TARGET),
})

Scope:New("Part", {
	Position = Scope:Computed(function(use)
		return ELEVATOR + Vector3.yAxis * use(Height)
	end),
})

-- Rendered runs every frame, for motion with no target
Scope:New("Part", {
	CFrame = Scope:Rendered(function()
		local Time = os.clock()

		return CFrame.new(FLOAT + Vector3.yAxis * math.sin(Time) * 2.5)
			* CFrame.Angles(0, Time * 0.6, 0)
	end),
})

Alpha:SetTarget(1)
Height:SetTarget(12)
]]

local function CreateLabel(scope : any, text : string)
	return scope:New("BillboardGui", {
		Name = "Label",
		Size = UDim2.fromOffset(200, 32),
		StudsOffset = Vector3.new(0, 2.5, 0),
		LightInfluence = 0,

		[Seam.Children] = {
			Text(scope, {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = Palette.CodeFont,
				Text = text,
				TextSize = 18,
				TextColor3 = Palette.Heading,
			}),
		},
	})
end

local function CreatePlatform(scope : any, parent : Instance, label : string, properties : {[any] : any})
	local Properties = {
		Name = label,
		Anchored = true,
		Material = Enum.Material.SmoothPlastic,
		Color = Palette.Body,
		Size = PLATFORM_SIZE,
		Parent = parent,

		[Seam.Children] = {
			CreateLabel(scope, label),
		},
	}

	for key, value in properties do
		Properties[key] = value
	end

	return scope:New("Part", Properties)
end

local function CreateTrailDot(scope : any, parent : Instance, curve : any)
	return scope:New("Part", {
		Name = "TrailDot",
		Anchored = true,
		CanCollide = false,
		CastShadow = false,
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.SmoothPlastic,
		Color = Palette.Muted,
		Size = Vector3.one * 0.6,
		Position = curve,
		Parent = parent,
	})
end

local function GetFloatCFrame()
	local Time = os.clock()

	return CFrame.new(FLOAT_BASE + Vector3.yAxis * math.sin(Time * FLOAT_SPEED) * FLOAT_HEIGHT) * CFrame.Angles(0, Time * SPIN_SPEED, 0)
end

function MovingPlatforms.Play(scope : any, _stage : Frame)
	local Eye = scope:Spring(INTRO_EYE, 3, 1)
	local Alpha = scope:Tween(scope:Value(0), TRAVEL_INFO)
	local Midpoint = scope:Spring(MIDPOINTS[1], 5, 0.6)
	local Height = scope:Spring(0, 10, 0.35)

	local Model = World.Build(scope, scope:Computed(function(use)
		return World.FrameStage(use(Eye), FOCUS)
	end))

	for index = 0, TRAIL_DOTS do
		CreateTrailDot(scope, Model, scope:Bezier(index / TRAIL_DOTS, ORIGIN, Midpoint, TARGET))
	end

	CreatePlatform(scope, Model, "Bezier", {
		Position = scope:Bezier(Alpha, ORIGIN, Midpoint, TARGET),
	})

	CreatePlatform(scope, Model, "Spring", {
		Position = scope:Computed(function(use)
			return ELEVATOR_BASE + Vector3.yAxis * use(Height)
		end),
	})

	CreatePlatform(scope, Model, "Rendered", {
		CFrame = scope:Rendered(GetFloatCFrame),
	})

	Eye:SetTarget(EYE)
	Timeline.Wait(1.2)

	for cycle = 1, CYCLES do
		local IsGoingOut = cycle % 2 == 1

		Midpoint:SetTarget(MIDPOINTS[cycle])
		Alpha:SetTarget(if IsGoingOut then 1 else 0)
		Height:SetTarget(if IsGoingOut then ELEVATOR_HEIGHT else 0)
		Timeline.WaitExact(TRAVEL_TIME)
	end

	Height:SetTarget(0)
	Timeline.Wait(1)
end

return MovingPlatforms
