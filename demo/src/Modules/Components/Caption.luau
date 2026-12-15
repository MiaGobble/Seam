-- Types
export type Properties = {
	Index : number,
	Count : number,
	Title : string,
	Features : {string},
	Parent : Instance,
}

-- Constants
const MARGIN = 64
const RISE_DISTANCE = 40

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Components = script.Parent
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local Chip = require(Components.Chip)
local Text = require(Components.Text)

-- Scene number, title, and the Seam features the scene uses
return function(scope : any, properties : Properties)
	local IsShown = scope:Value(false)
	local Rise = scope:Spring(scope:Computed(function(use)
		return if use(IsShown) then 0 else RISE_DISTANCE
	end), 18, 0.7)
	local Chips = {
		scope:New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}

	for index, feature in properties.Features do
		table.insert(Chips, Chip(scope, {
			Name = feature,
			LayoutOrder = index,
			Text = feature,
		}))
	end

	local Caption = scope:New("Frame", {
		Name = "Caption",
		AnchorPoint = Vector2.new(0, 1),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = properties.Parent,

		Position = scope:Computed(function(use)
			return UDim2.new(0, MARGIN, 1, use(Rise) - MARGIN)
		end),

		[Seam.Children] = {
			scope:New("UIListLayout", {
				Padding = UDim.new(0, 14),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			Text(scope, {
				Name = "Number",
				LayoutOrder = 1,
				Text = `{("%02d"):format(properties.Index)} / {("%02d"):format(properties.Count)}`,
				TextSize = 16,
				TextColor3 = Palette.Muted,
			}),

			Text(scope, {
				Name = "Title",
				LayoutOrder = 2,
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = properties.Title,
				TextSize = 44,
				TextColor3 = Palette.Heading,
			}),

			scope:New("Frame", {
				Name = "Features",
				LayoutOrder = 3,
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,

				[Seam.Children] = Chips,
			}),
		},
	})

	IsShown:Set(true)

	return Caption
end
