local UpdateTitle = {}

-- Constants
const WORD = "Seam 2.1"
const LETTER_DELAY = 0.06
const LETTER_SIZE = 100 -- The largest TextSize Roblox draws
const SPACE_WIDTH = 32
const HIDDEN_POSITION = UDim2.fromOffset(0, 140)
const SHOWN_POSITION = UDim2.fromOffset(0, 0)
const HIDDEN_ROTATION = 24
const SQUARE_COUNT = 18
const DRIFT = 0.08
const HOLD_TIME = 3.6
const LEAVE_TIME = 0.7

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

UpdateTitle.Title = "What's new in 2.1"
UpdateTitle.Features = {"Spring", "Delay", "Lerp"}
UpdateTitle.Code = [[
local Progress = Scope:Spring(0, 20, 0.45)

for index, letter in ("Seam 2.1"):split("") do
	local Shown = Scope:Delay(Progress, index * 0.06)

	Scope:New("TextLabel", {
		Text = letter,
		LayoutOrder = index,
		Position = Scope:Lerp(Shown, BELOW, IN_PLACE),
		Rotation = Scope:Lerp(Shown, 24, 0),
		TextTransparency = Scope:Lerp(Shown, 1, 0),
	})
end

Progress:SetTarget(1)
]]

local function CreateLetter(scope : any, letter : string, index : number, progress : any)
	local Shown = scope:Delay(progress, index * LETTER_DELAY)

	return scope:New("Frame", {
		Name = letter,
		LayoutOrder = index,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,

		[Seam.Children] = {
			scope:New("TextLabel", {
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = letter,
				TextSize = LETTER_SIZE,
				TextColor3 = Palette.Heading,
				Position = scope:Lerp(Shown, HIDDEN_POSITION, SHOWN_POSITION),
				Rotation = scope:Lerp(Shown, HIDDEN_ROTATION, 0),
				TextTransparency = scope:Lerp(Shown, 1, 0),
				ZIndex = 2,
			}),
		},
	})
end

local function CreateSpace(scope : any, index : number)
	return scope:New("Frame", {
		Name = "Space",
		LayoutOrder = index,
		Size = UDim2.fromOffset(SPACE_WIDTH, 1),
		BackgroundTransparency = 1,
	})
end

local function CreateDrift(scope : any, middle : number) : any
	return scope:Spring(scope:Randomizer(middle - DRIFT, middle + DRIFT, 0.7), 2.5, 0.8)
end

local function CreateDriftingSquare(scope : any, stage : Frame)
	local Size = math.random(8, 34)
	local X = CreateDrift(scope, math.random())
	local Y = CreateDrift(scope, math.random() * 0.75)

	scope:New("Frame", {
		Name = "Square",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(Size, Size),
		Rotation = scope:Spring(scope:Randomizer(-90, 90, 0.9), 2, 0.8),
		BackgroundColor3 = Palette.Chip,
		BorderSizePixel = 0,
		Parent = stage,

		Position = scope:Computed(function(use)
			return UDim2.fromScale(use(X), use(Y))
		end),
	})
end

function UpdateTitle.Play(scope : any, stage : Frame)
	local Progress = scope:Spring(0, 20, 0.45)
	local Letters = {}

	for index, letter in WORD:split("") do
		table.insert(Letters, if letter == " " then CreateSpace(scope, index) else CreateLetter(scope, letter, index, Progress))
	end

	for _ = 1, SQUARE_COUNT do
		CreateDriftingSquare(scope, stage)
	end

	scope:New("Frame", {
		Name = "Word",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.new(1, 0, 0, LETTER_SIZE),
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			Letters,
		},
	})

	Progress:SetTarget(1)
	Timeline.Wait(HOLD_TIME)
	Progress:SetTarget(0)
	Timeline.WaitExact(LEAVE_TIME)
end

return UpdateTitle
