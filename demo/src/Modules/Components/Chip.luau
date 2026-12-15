-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Components = script.Parent
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local Text = require(Components.Text)

-- Constants extended
const DEFAULTS = {
	BackgroundColor3 = Palette.Chip,
	BackgroundTransparency = 0,
	BorderSizePixel = 0,
	FontFace = Palette.CodeFont,
	TextSize = 16,
	TextColor3 = Palette.Heading,
}

-- A small code-font label on a grey block, like the feature tags on the website
return function(scope : any, properties : {[any] : any})
	local Properties = table.clone(DEFAULTS)
	local Children = {
		scope:New("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}),
	}

	for key, value in properties do
		Properties[key] = value
	end

	for _, child in properties[Seam.Children] or {} do
		table.insert(Children, child)
	end

	Properties[Seam.Children] = Children

	return Text(scope, Properties)
end
