local UpdateOutro = {}

-- Constants
const MARGIN = 64
const TOP = 56
const CHIP_DELAY = 0.03
const CHIP_GAP = 10
const CHIP_TEXT_SIZE = 22
const RIPPLE_SCALE = 0.18
const RIPPLE_COUNT = 4
const RIPPLE_TIME = 1.8
const CLOSING_DELAY = 1.6
const INSTALL_COMMAND = "pesde add miagobble/seam"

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
local Chip = require(Components.Chip)
local Text = require(Components.Text)

UpdateOutro.Title = "Seam 2.1"
UpdateOutro.Features = {}
UpdateOutro.IsBare = true
UpdateOutro.Code = [[
-- pesde add miagobble/seam
local Seam = require(Packages.Seam)
local Scope = Seam.Scope(Seam)

local Progress = Scope:Spring(0, 20, 0.5)

for index, item in Items do
	local Shown = Scope:Delay(Progress, index * 0.05)

	Scope:New(item, {
		Position = Scope:Lerp(Shown, HIDDEN, SHOWN),
		Rotation = Scope:Lerp(Shown, 15, 0),
	})
end

Progress:SetTarget(1)
]]

-- Every feature the tour showed, in the order it first appeared
local function GetFeatures(scenes : {any}) : {string}
	local Features = {}

	for _, scene in scenes do
		for _, feature in scene.Features do
			if not table.find(Features, feature) then
				table.insert(Features, feature)
			end
		end
	end

	return Features
end

local function CreateChip(scope : any, feature : string, index : number, progress : any, ripple : any)
	local Shown = scope:Delay(progress, index * CHIP_DELAY)
	local Ripple = scope:Delay(ripple, index * CHIP_DELAY)

	return Chip(scope, {
		Name = feature,
		LayoutOrder = index,
		Text = feature,
		TextSize = CHIP_TEXT_SIZE,
		BackgroundColor3 = scope:Lerp(Ripple, Palette.Chip, Palette.Muted),

		[Seam.Children] = {
			scope:New("UIScale", {
				Scale = scope:Computed(function(use)
					return math.max(use(Shown) + use(Ripple) * RIPPLE_SCALE, 0)
				end),
			}),
		},
	})
end

function UpdateOutro.Play(scope : any, stage : Frame, scenes : {any})
	local Progress = scope:Spring(0, 20, 0.45)
	local Closing = scope:Spring(0, 14, 0.55)
	local Ripple = scope:Spring(0, 9, 0.7)
	local Transparency = scope:Lerp(Closing, 1, 0)
	local Chips = {}

	for index, feature in GetFeatures(scenes) do
		table.insert(Chips, CreateChip(scope, feature, index, Progress, Ripple))
	end

	scope:New("Frame", {
		Name = "Features",
		Position = UDim2.fromOffset(MARGIN, TOP),
		Size = UDim2.new(1, -MARGIN * 2, 0.5, 0),
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Wraps = true,
				Padding = UDim.new(0, CHIP_GAP),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			Chips,
		},
	})

	scope:New("Frame", {
		Name = "Closing",
		AnchorPoint = Vector2.new(0, 1),
		Position = scope:Lerp(Closing, UDim2.new(0, MARGIN, 1, 160), UDim2.new(0, MARGIN, 1, -MARGIN)),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				Padding = UDim.new(0, 14),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			Text(scope, {
				Name = "Name",
				LayoutOrder = 1,
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = "Seam 2.1",
				TextSize = 96,
				TextColor3 = Palette.Heading,
				TextTransparency = Transparency,
			}),

			Chip(scope, {
				Name = "Install",
				LayoutOrder = 2,
				Text = INSTALL_COMMAND,
				TextSize = 20,
				TextTransparency = Transparency,
				BackgroundTransparency = Transparency,
			}),
		},
	})

	Progress:SetTarget(1)
	Timeline.Wait(CLOSING_DELAY)
	Closing:SetTarget(1)

	for _ = 1, RIPPLE_COUNT do
		Timeline.Wait(RIPPLE_TIME)
		Ripple:Set(1)
	end

	Timeline.Wait(RIPPLE_TIME)
end

return UpdateOutro
