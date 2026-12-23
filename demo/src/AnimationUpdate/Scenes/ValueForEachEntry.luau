local ValueForEachEntry = {}

-- Constants
const MARGIN = 64
const TOP = 72
const ROW_HEIGHT = 124
const BAR_WIDTH = 620
const NUDGE = 40
const AMOUNT_POP = 1.6
const STAT_NAMES = {"Health", "Stamina", "Mana", "Luck"}
const STARTING_STATS = {
	Health = 100,
	Stamina = 60,
	Mana = 35,
	Luck = 80,
}
const CHANGES = {
	{"Health", 45},
	{"Mana", 90},
	{"Luck", 20},
	{"Health", 70},
	{"Stamina", 15},
	{"Mana", 10},
	{"Health", 100},
	{"Luck", 95},
	{"Stamina", 100},
}
const CHANGE_TIME = 0.8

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

ValueForEachEntry.Title = "Turn a table into values"
ValueForEachEntry.Features = {"MapValues", "OnChanged", "Spring"}
ValueForEachEntry.Code = [[
local Stats = Scope:MapValues({
	Health = 100,
	Stamina = 60,
	Mana = 35,
	Luck = 80,
})

for name, stat in Stats do
	local Shown = Scope:Spring(stat, 14, 0.5)

	Scope:New("Frame", {
		Size = Scope:Computed(function(use)
			return UDim2.fromScale(use(Shown) / 100, 1)
		end),
	})
end

Stats.Health:Set(45)
]]

local function CreateRow(scope : any, stage : Frame, row : number, name : string, stat : any)
	local Shown = scope:Spring(stat, 14, 0.5)
	local Nudge = scope:Spring(0, 18, 0.35)
	local AmountScale = scope:Spring(1, 16, 0.4)
	local UpdateCount = scope:Value(0)

	scope:OnChanged(stat, function()
		UpdateCount:Set(UpdateCount:Get() + 1)
		Nudge:Set(NUDGE)
		AmountScale:Set(AMOUNT_POP)
	end)

	scope:New("Frame", {
		Name = name,
		Size = UDim2.fromOffset(BAR_WIDTH, 72),
		BackgroundTransparency = 1,
		Parent = stage,

		Position = scope:Computed(function(use)
			return UDim2.fromOffset(MARGIN + use(Nudge), TOP + (row - 1) * ROW_HEIGHT)
		end),

		[Seam.Children] = {
			Text(scope, {
				Name = "Name",
				Text = name,
				TextSize = 24,
				TextColor3 = Palette.Heading,
			}),

			Text(scope, {
				Name = "Amount",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0, 14),
				FontFace = Palette.CodeFont,
				TextSize = 24,
				TextColor3 = Palette.Heading,

				Text = scope:Computed(function(use)
					return `{math.round(use(Shown))}`
				end),

				[Seam.Children] = {
					scope:New("UIScale", {
						Scale = AmountScale,
					}),
				},
			}),

			Text(scope, {
				Name = "Updates",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(1, 40, 0, 52),
				FontFace = Palette.CodeFont,
				TextSize = 16,
				TextColor3 = Palette.Muted,

				Text = scope:Computed(function(use)
					return `Updates: {use(UpdateCount)}`
				end),
			}),

			scope:New("Frame", {
				Name = "Bar",
				Position = UDim2.fromOffset(0, 42),
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundColor3 = Palette.Chip,
				BorderSizePixel = 0,
				ClipsDescendants = true,

				[Seam.Children] = {
					scope:New("Frame", {
						Name = "Fill",
						BackgroundColor3 = Palette.Heading,
						BorderSizePixel = 0,

						Size = scope:Computed(function(use)
							return UDim2.fromScale(use(Shown) / 100, 1)
						end),
					}),
				},
			}),
		},
	})
end

function ValueForEachEntry.Play(scope : any, stage : Frame)
	local Stats = scope:MapValues(STARTING_STATS)

	for row, name in STAT_NAMES do
		CreateRow(scope, stage, row, name, Stats[name])
	end

	Timeline.Wait(0.6)

	for _, change in CHANGES do
		Stats[change[1]]:Set(change[2])
		Timeline.Wait(CHANGE_TIME)
	end

	Timeline.Wait(0.4)
end

return ValueForEachEntry
