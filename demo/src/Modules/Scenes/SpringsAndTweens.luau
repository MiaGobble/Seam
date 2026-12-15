local SpringsAndTweens = {}

-- Constants
const SQUARE_SIZE = 44
const LANE_HEIGHT = 150
const TOP = 0.1
const TRACK_START = 0.12
const TRACK_END = 0.92
const TARGETS = {0.85, 0.2, 0.6, 0.95, 0.1, 0.5}
const MOVE_INTERVAL = 1.7
const TWEEN_INFO = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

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
local Text = require(Components.Text)

SpringsAndTweens.Title = "Springs and tweens"
SpringsAndTweens.Features = {"Value", "Tween", "Spring", "Computed"}
SpringsAndTweens.Code = [[
local Target = Scope:Value(0.15)

-- Three animations chasing the same goal
local Tweened = Scope:Tween(Target, TweenInfo.new(0.6))
local Smooth = Scope:Spring(Target, 14, 1)
local Bouncy = Scope:Spring(Target, 14, 0.35)

Scope:New("Frame", {
	Position = Scope:Computed(function(use)
		return UDim2.fromScale(use(Bouncy), 0.5)
	end),
})

-- Every animation retargets on its own
Target:Set(0.85)
]]

local function GetTrackPosition(progress : number)
	return TRACK_START + (TRACK_END - TRACK_START) * progress
end

local function CreateLane(scope : any, stage : Frame, index : number, label : string, motion : any)
	local LaneTop = UDim2.new(0, 0, TOP, (index - 1) * LANE_HEIGHT)

	Text(scope, {
		Name = `{label}Label`,
		Position = LaneTop + UDim2.fromOffset(64, 0),
		FontFace = Palette.CodeFont,
		Text = label,
		TextSize = 16,
		TextColor3 = Palette.Muted,
		Parent = stage,
	})

	scope:New("Frame", {
		Name = `{label}Track`,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(TRACK_START, 0, TOP, (index - 1) * LANE_HEIGHT + 60),
		Size = UDim2.new(TRACK_END - TRACK_START, 0, 0, 2),
		BackgroundColor3 = Palette.Divider,
		BorderSizePixel = 0,
		Parent = stage,
	})

	scope:New("Frame", {
		Name = label,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(SQUARE_SIZE, SQUARE_SIZE),
		BackgroundColor3 = Palette.Heading,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = stage,

		Position = scope:Computed(function(use)
			return UDim2.new(GetTrackPosition(use(motion)), 0, TOP, (index - 1) * LANE_HEIGHT + 60)
		end),
	})
end

function SpringsAndTweens.Play(scope : any, stage : Frame)
	local Target = scope:Value(0.15)

	CreateLane(scope, stage, 1, "Tween  Quad, 0.6s", scope:Tween(Target, TWEEN_INFO))
	CreateLane(scope, stage, 2, "Spring  speed 14, dampening 1", scope:Spring(Target, 14, 1))
	CreateLane(scope, stage, 3, "Spring  speed 14, dampening 0.35", scope:Spring(Target, 14, 0.35))

	scope:New("Frame", {
		Name = "Goal",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.new(0, 2, 0, LANE_HEIGHT * 3 - 20),
		BackgroundColor3 = Palette.Muted,
		BorderSizePixel = 0,
		Parent = stage,

		Position = scope:Computed(function(use)
			return UDim2.new(GetTrackPosition(use(Target)), 0, TOP, 20)
		end),
	})

	Timeline.Wait(1)

	for _, target in TARGETS do
		Target:Set(target)
		Timeline.Wait(MOVE_INTERVAL)
	end
end

return SpringsAndTweens
