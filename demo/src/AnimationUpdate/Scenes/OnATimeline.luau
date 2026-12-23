local OnATimeline = {}

-- Constants
const SQUARE_SIZE = 72
const PATH_LEFT = 0.52
const PATH_RIGHT = 0.86
const PATH_TOP = 0.16
const PATH_BOTTOM = 0.56
const COUNT_TIME = 0.6
const STEP_TIME = 0.4
const COUNT_POP = 1.7
const COUNT_KICK = 14
const FIRST_PLAY_TIME = 3.4
const PAUSE_TIME = 1
const LAST_PLAY_TIME = 2.8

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

OnATimeline.Title = "Sequence values over time"
OnATimeline.Features = {"Sequenced", "Spring", "OnChanged"}
OnATimeline.Code = [[
local IsPlaying = Scope:Value(true)

local Countdown = Scope:Sequenced({
	{0, function() return "3" end},
	{0.6, function() return "2" end},
	{0.6, function() return "1" end},
	{0.6, function() return "Go!" end},
}, {
	Looped = true,
	LoopDelayTime = 0.6,
	IsPlaying = IsPlaying,
})

local TextScale = Scope:Spring(1, 18, 0.4)

Scope:OnChanged(Countdown, function()
	TextScale:Set(1.7)
end)

Scope:New("Frame", {
	Position = Scope:Spring(Path, 22, 0.55),
})

IsPlaying:Set(false) -- Pause
]]

local function GetTopLeft()
	return UDim2.fromScale(PATH_LEFT, PATH_TOP)
end

local function GetTopRight()
	return UDim2.fromScale(PATH_RIGHT, PATH_TOP)
end

local function GetBottomRight()
	return UDim2.fromScale(PATH_RIGHT, PATH_BOTTOM)
end

local function GetBottomLeft()
	return UDim2.fromScale(PATH_LEFT, PATH_BOTTOM)
end

-- Lights up while the square is on it
local function CreateCorner(scope : any, stage : Frame, position : UDim2, path : any)
	local Progress = scope:Spring(scope:Computed(function(use)
		return if use(path) == position then 1 else 0
	end), 14, 0.5)

	scope:New("Frame", {
		Name = "Corner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = scope:Lerp(Progress, UDim2.fromOffset(SQUARE_SIZE, SQUARE_SIZE), UDim2.fromOffset(SQUARE_SIZE + 48, SQUARE_SIZE + 48)),
		BackgroundColor3 = scope:Lerp(Progress, Palette.Divider, Palette.Chip),
		BorderSizePixel = 0,
		Parent = stage,
	})
end

local function CreateCountdown(scope : any, stage : Frame, countdown : any)
	local TextScale = scope:Spring(1, 18, 0.4)
	local Angle = scope:Spring(0, 16, 0.35)

	scope:OnChanged(countdown, function()
		TextScale:Set(COUNT_POP)
		Angle:Set(COUNT_KICK)
	end)

	Text(scope, {
		Name = "Countdown",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.24, 0.34),
		Rotation = Angle,
		FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
		Text = countdown,
		TextSize = 100,
		TextColor3 = Palette.Heading,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIScale", {
				Scale = TextScale,
			}),
		},
	})
end

function OnATimeline.Play(scope : any, stage : Frame)
	local IsPlaying = scope:Value(true)
	local Turns = 0

	local Countdown = scope:Sequenced({
		{0, function() return "3" end},
		{COUNT_TIME, function() return "2" end},
		{COUNT_TIME, function() return "1" end},
		{COUNT_TIME, function() return "Go!" end},
	}, {
		Looped = true,
		LoopDelayTime = COUNT_TIME,
		IsPlaying = IsPlaying,
	})

	local Path = scope:Sequenced({
		{0, GetTopLeft},
		{STEP_TIME, GetTopRight},
		{STEP_TIME, GetBottomRight},
		{STEP_TIME, GetBottomLeft},
	}, {
		Looped = true,
		LoopDelayTime = STEP_TIME,
		IsPlaying = IsPlaying,
	})

	local Turn = scope:Sequenced({
		{STEP_TIME, function()
			Turns += 1

			return Turns * 90
		end},
	}, {
		Looped = true,
		IsPlaying = IsPlaying,
	})

	local Angle = scope:Computed(function(use)
		return use(Turn) or 0
	end)

	for _, getPosition in {GetTopLeft, GetTopRight, GetBottomRight, GetBottomLeft} do
		CreateCorner(scope, stage, getPosition(), Path)
	end

	CreateCountdown(scope, stage, Countdown)

	Text(scope, {
		Name = "Status",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.24, 0.52),
		FontFace = Palette.CodeFont,
		TextColor3 = Palette.Muted,
		Parent = stage,

		Text = scope:Computed(function(use)
			return `IsPlaying = {use(IsPlaying)}`
		end),
	})

	scope:New("Frame", {
		Name = "Square",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = scope:Spring(Path, 22, 0.55),
		Rotation = scope:Spring(Angle, 18, 0.5),
		Size = UDim2.fromOffset(SQUARE_SIZE, SQUARE_SIZE),
		BackgroundColor3 = Palette.Heading,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = stage,
	})

	-- The sequences keep their own clock, so these are not sped up
	Timeline.WaitExact(FIRST_PLAY_TIME)
	IsPlaying:Set(false)
	Timeline.WaitExact(PAUSE_TIME)
	IsPlaying:Set(true)
	Timeline.WaitExact(LAST_PLAY_TIME)
end

return OnATimeline
