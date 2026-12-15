-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local Palette = require(Data.Palette)

-- Constants extended
const DEFAULTS = {
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundTransparency = 1,
	FontFace = Palette.BodyFont,
	TextSize = 18,
	TextColor3 = Palette.Body,
	TextXAlignment = Enum.TextXAlignment.Left,
}

-- A TextLabel with the demo's defaults. Any property passed in wins
return function(scope : any, properties : {[any] : any})
	local Properties = table.clone(DEFAULTS)

	for key, value in properties do
		Properties[key] = value
	end

	return scope:New("TextLabel", Properties)
end
