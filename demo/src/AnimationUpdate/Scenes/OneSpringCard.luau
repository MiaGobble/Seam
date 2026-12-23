local OneSpringCard = {}

-- Constants
const CLOSED_SIZE = UDim2.fromOffset(220, 90)
const OPEN_SIZE = UDim2.fromOffset(500, 380)
const CLOSED_COLOR = Color3.fromHex("#242424")
const OPEN_COLOR = Color3.fromHex("#e6e6e6")
const CLOSED_RADIUS = UDim.new(0, 45)
const OPEN_RADIUS = UDim.new(0, 8)
const CARD_POSITION = UDim2.fromScale(0.5, 0.33)
const METER_POSITION = UDim2.fromScale(0.5, 0.63)
const METER_WIDTH = 500
const ROWS = {"Find the map", "Talk to the smith", "Catch five fish"}
const ROW_DELAY = 0.07
const ROW_TOP = 120
const ROW_GAP = 78
const ROW_RISE = 90
const ROW_FADE_START = 0.7
const CYCLES = 3
const OPEN_TIME = 1.7
const CLOSED_TIME = 1.2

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

OneSpringCard.Title = "Lerp between two values"
OneSpringCard.Features = {"Lerp", "Spring", "Delay"}
OneSpringCard.Code = [[
local Progress = Scope:Spring(0, 14, 0.45)

Scope:New("Frame", {
	Size = Scope:Lerp(Progress, SMALL, LARGE),
	Rotation = Scope:Lerp(Progress, -8, 0),
	BackgroundColor3 = Scope:Lerp(Progress, GREY, WHITE),

	[Children] = {
		Scope:New("UICorner", {
			CornerRadius = Scope:Lerp(Progress, PILL, CARD),
		}),
	},
})

for index, row in Rows do
	local Shown = Scope:Delay(Progress, index * 0.07)

	Scope:New(row, {
		Position = Scope:Lerp(Shown, BELOW, IN_PLACE),
	})
end

Progress:SetTarget(1) -- Open
Progress:SetTarget(0) -- Close
]]

local function CreateRow(scope : any, progress : any, text : string, index : number)
	local Shown = scope:Delay(progress, index * ROW_DELAY)
	local Top = ROW_TOP + (index - 1) * ROW_GAP

	-- Follows the card too, so no row is left outside when it closes
	local Transparency = scope:Computed(function(use)
		local Visible = math.min(use(progress), use(Shown))

		return math.clamp((1 - Visible) / (1 - ROW_FADE_START), 0, 1)
	end)

	return scope:New("Frame", {
		Name = text,
		Position = scope:Lerp(Shown, UDim2.fromOffset(32, Top + ROW_RISE), UDim2.fromOffset(32, Top)),
		Size = UDim2.new(1, -64, 0, 60),
		BackgroundColor3 = Palette.Chip,
		BackgroundTransparency = Transparency,
		BorderSizePixel = 0,

		[Seam.Children] = {
			Text(scope, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 20, 0.5, 0),
				Text = text,
				TextSize = 20,
				TextColor3 = Palette.Heading,
				TextTransparency = Transparency,
			}),
		},
	})
end

local function CreateMeter(scope : any, stage : Frame, progress : any)
	scope:New("Frame", {
		Name = "Meter",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = METER_POSITION,
		Size = UDim2.fromOffset(METER_WIDTH, 2),
		BackgroundColor3 = Palette.Chip,
		BorderSizePixel = 0,
		Parent = stage,

		[Seam.Children] = {
			scope:New("Frame", {
				Name = "Marker",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(4, 24),
				BackgroundColor3 = Palette.Heading,
				BorderSizePixel = 0,
				Position = scope:Lerp(progress, UDim2.fromScale(0, 0.5), UDim2.fromScale(1, 0.5)),
			}),

			Text(scope, {
				Name = "Value",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 24),
				FontFace = Palette.CodeFont,
				TextColor3 = Palette.Muted,

				Text = scope:Computed(function(use)
					return ("Progress %.2f"):format(use(progress))
				end),
			}),
		},
	})
end

function OneSpringCard.Play(scope : any, stage : Frame)
	local Progress = scope:Spring(0, 14, 0.45)
	local Rows = {}

	for index, text in ROWS do
		table.insert(Rows, CreateRow(scope, Progress, text, index))
	end

	scope:New("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = CARD_POSITION,
		BorderSizePixel = 0,
		Parent = stage,
		Size = scope:Lerp(Progress, CLOSED_SIZE, OPEN_SIZE),
		Rotation = scope:Lerp(Progress, -8, 0),
		BackgroundColor3 = scope:Lerp(Progress, CLOSED_COLOR, OPEN_COLOR),

		[Seam.Children] = {
			scope:New("UICorner", {
				CornerRadius = scope:Lerp(Progress, CLOSED_RADIUS, OPEN_RADIUS),
			}),

			Text(scope, {
				Name = "Heading",
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = "Quests",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = scope:Lerp(Progress, UDim2.fromScale(0.5, 0.5), UDim2.new(0.5, 0, 0, 64)),
				TextSize = scope:Lerp(Progress, 24, 40),
				TextColor3 = scope:Lerp(Progress, OPEN_COLOR, Palette.Background),
			}),

			Rows,
		},
	})

	CreateMeter(scope, stage, Progress)
	Timeline.Wait(0.5)

	for _ = 1, CYCLES do
		Progress:SetTarget(1)
		Timeline.Wait(OPEN_TIME)
		Progress:SetTarget(0)
		Timeline.Wait(CLOSED_TIME)
	end
end

return OneSpringCard
