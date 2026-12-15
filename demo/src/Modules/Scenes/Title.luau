local Title = {}

-- Constants
const WORD = "Seam"
const LETTER_DELAY = 0.09
const DROP_DISTANCE = 140
const LETTER_SIZE = 100 -- The largest TextSize Roblox draws
const TAGLINE_GAP = 20
const TAGLINE_DELAY = 0.6
const HOLD_TIME = 3.5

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

Title.Title = "Meet Seam"
Title.Features = {"Scope", "New", "Value", "Computed", "Spring"}
Title.Code = [[
local Scope = Seam.Scope(Seam)

for index, letter in ("Seam"):split("") do
	local IsShown = Scope:Value(false)

	local Drop = Scope:Spring(Scope:Computed(function(use)
		return if use(IsShown) then 0 else 140
	end), 20, 0.45)

	Scope:New("TextLabel", {
		Text = letter,
		LayoutOrder = index,
		Position = Scope:Computed(function(use)
			return UDim2.fromOffset(0, use(Drop))
		end),
		Rotation = Scope:Computed(function(use)
			return use(Drop) / 6
		end),
	})

	task.wait(0.09)
	IsShown:Set(true)
end
]]

local function CreateLetter(scope : any, letter : string, index : number, isShown : any)
	local Drop = scope:Spring(scope:Computed(function(use)
		return if use(isShown) then 0 else DROP_DISTANCE
	end), 20, 0.45)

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

				Position = scope:Computed(function(use)
					return UDim2.fromOffset(0, use(Drop))
				end),

				Rotation = scope:Computed(function(use)
					return use(Drop) / 6
				end),

				TextTransparency = scope:Computed(function(use)
					return use(Drop) / DROP_DISTANCE
				end),
			}),
		},
	})
end

function Title.Play(scope : any, stage : Frame)
	local LettersShown = {}
	local Letters = {
		scope:New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	local IsTaglineShown = scope:Value(false)

	for index, letter in WORD:split("") do
		local IsShown = scope:Value(false)

		table.insert(LettersShown, IsShown)
		table.insert(Letters, CreateLetter(scope, letter, index, IsShown))
	end

	scope:New("Frame", {
		Name = "Word",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 0, 0, LETTER_SIZE),
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = Letters,
	})

	Text(scope, {
		Name = "Tagline",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, TAGLINE_GAP),
		FontFace = Palette.HeadingFont,
		Text = "Code really can be beautiful.",
		TextSize = 34,
		TextColor3 = Palette.Body,
		Parent = stage,

		TextTransparency = scope:Tween(scope:Computed(function(use)
			return if use(IsTaglineShown) then 0 else 1
		end), TweenInfo.new(0.8)),
	})

	for _, isShown in LettersShown do
		isShown:Set(true)
		Timeline.Wait(LETTER_DELAY)
	end

	Timeline.Wait(TAGLINE_DELAY)
	IsTaglineShown:Set(true)
	Timeline.Wait(HOLD_TIME)
end

return Title
