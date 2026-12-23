local ChoppyAndRandom = {}

-- Constants
const SQUARE_SIZE = 56
const LANE_START = 0.1
const LANE_END = 0.9
const SMOOTH_TOP = 0.14
const HELD_TOP = 0.3
const LABEL_RISE = 64
const HOLD_INTERVAL = 0.12
const BAR_COUNT = 9
const BAR_WIDTH = 28
const BAR_GAP = 12
const BAR_BOTTOM = 0.64
const BAR_HEIGHT = 200
const FLICKER_LEFT = 0.1
const BARS_LEFT = 0.56
const TARGETS = {1, 0, 0.7, 0.2, 1, 0}
const MOVE_INTERVAL = 1.5

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local Modules = script.Parent.Parent
local Components = Modules.Components
local Palette = require(Data.Palette)
local Timeline = require(Modules.Timeline)
local Text = require(Components.Text)

ChoppyAndRandom.Title = "Hold and randomize values"
ChoppyAndRandom.Features = {"Hold", "Randomizer", "Spring"}
ChoppyAndRandom.Code = [[
local X = Scope:Spring(0, 7, 0.55)

-- Updates every 0.12 seconds
local Held = Scope:Hold(X, 0.12)

-- Picks a number from 0 to 1 every 0.1 seconds
Scope:New("Frame", {
	BackgroundTransparency = Scope:Randomizer(0, 1, 0.1),
})

local Height = Scope:Spring(
	Scope:Randomizer(0.1, 1, 0.25),
	12,
	0.5
)

Scope:New("Frame", {
	Size = Scope:Lerp(Height, FLAT, TALL),
})
]]

local function CreateLabel(scope : any, stage : Frame, text : string, position : UDim2)
	Text(scope, {
		Name = `{text}Label`,
		Position = position,
		FontFace = Palette.CodeFont,
		Text = text,
		TextSize = 16,
		TextColor3 = Palette.Muted,
		Parent = stage,
	})
end

local function CreateLane(scope : any, stage : Frame, label : string, motion : any, top : number)
	CreateLabel(scope, stage, label, UDim2.new(LANE_START, -SQUARE_SIZE / 2, top, -LABEL_RISE))

	scope:New("Frame", {
		Name = label,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = scope:Lerp(motion, UDim2.fromScale(LANE_START, top), UDim2.fromScale(LANE_END, top)),
		Rotation = scope:Lerp(motion, 0, 360),
		Size = UDim2.fromOffset(SQUARE_SIZE, SQUARE_SIZE),
		BackgroundColor3 = Palette.Heading,
		BorderSizePixel = 0,
		Parent = stage,
	})
end

local function CreateBar(scope : any, stage : Frame, left : number, index : number, properties : {[any] : any})
	local Properties = {
		Name = "Bar",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(left, (index - 1) * (BAR_WIDTH + BAR_GAP) - SQUARE_SIZE / 2, BAR_BOTTOM, 0),
		Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT),
		BackgroundColor3 = Palette.Heading,
		BorderSizePixel = 0,
		Parent = stage,
	}

	for key, value in properties do
		Properties[key] = value
	end

	scope:New("Frame", Properties)
end

function ChoppyAndRandom.Play(scope : any, stage : Frame)
	local X = scope:Spring(0, 7, 0.55)

	CreateLane(scope, stage, "Spring", X, SMOOTH_TOP)
	CreateLane(scope, stage, "Hold", scope:Hold(X, HOLD_INTERVAL), HELD_TOP)
	CreateLabel(scope, stage, "Randomizer", UDim2.new(FLICKER_LEFT, -SQUARE_SIZE / 2, BAR_BOTTOM, 14))
	CreateLabel(scope, stage, "Spring + Randomizer", UDim2.new(BARS_LEFT, -SQUARE_SIZE / 2, BAR_BOTTOM, 14))

	for index = 1, BAR_COUNT do
		local Height = scope:Spring(scope:Randomizer(0.1, 1, 0.25), 12, 0.5)

		CreateBar(scope, stage, FLICKER_LEFT, index, {
			BackgroundTransparency = scope:Randomizer(0, 1, 0.1),
		})

		CreateBar(scope, stage, BARS_LEFT, index, {
			Size = scope:Lerp(Height, UDim2.fromOffset(BAR_WIDTH, 0), UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT)),
		})
	end

	Timeline.Wait(0.4)

	for _, target in TARGETS do
		X:SetTarget(target)
		Timeline.Wait(MOVE_INTERVAL)
	end
end

return ChoppyAndRandom
