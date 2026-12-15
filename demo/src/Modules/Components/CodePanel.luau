-- Types
export type Properties = {
	Code : string,
	Parent : Instance,
}

-- Constants
const CHARACTERS_PER_SECOND = 260
const PADDING = UDim.new(0, 48)
const TEXT_COLOR = Color3.fromHex("#f8f8f2")

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Modules = script.Parent.Parent
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local HighlightLuau = require(Modules.HighlightLuau)

-- Types the scene's code in, one character at a time
return function(scope : any, properties : Properties)
	local CharacterCount = utf8.len((properties.Code:gsub("\t", "    ")))
	local VisibleCount = scope:Value(0)
	local TypeInfo = TweenInfo.new(CharacterCount / CHARACTERS_PER_SECOND, Enum.EasingStyle.Linear)

	local Panel = scope:New("Frame", {
		Name = "CodePanel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.4, 1),
		BackgroundColor3 = Palette.Code,
		BorderSizePixel = 0,
		Parent = properties.Parent,

		[Seam.Children] = {
			scope:New("UIPadding", {
				PaddingTop = PADDING,
				PaddingBottom = PADDING,
				PaddingLeft = PADDING,
				PaddingRight = PADDING,
			}),

			scope:New("TextLabel", {
				Name = "Language",
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1,
				FontFace = Palette.BodyFont,
				Text = "LUAU",
				TextSize = 14,
				TextColor3 = Palette.Muted,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),

			scope:New("TextLabel", {
				Name = "Code",
				Position = UDim2.fromOffset(0, 44),
				Size = UDim2.new(1, 0, 1, -44),
				BackgroundTransparency = 1,
				FontFace = Palette.CodeFont,
				RichText = true,
				Text = HighlightLuau(properties.Code),
				TextSize = 19,
				LineHeight = 1.25,
				TextColor3 = TEXT_COLOR,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				MaxVisibleGraphemes = scope:Tween(VisibleCount, TypeInfo),
			}),
		},
	})

	VisibleCount:Set(CharacterCount)

	return Panel
end
