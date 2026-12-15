local Themes = {}

-- Types
type ThemeColors = {
	Window : Color3,
	Surface : Color3,
	Title : Color3,
	Label : Color3,
	Primary : Color3,
	PrimaryText : Color3,
	Secondary : Color3,
	On : Color3,
	Off : Color3,
}

-- Constants
const MARGIN = 64
const TOP = 56
const ROW_HEIGHT = 64
const SWITCH_INTERVAL = 2.2
const THEME_ORDER = {"Light", "Paper", "Dark", "Light"}
const SETTINGS = {
	{Name = "Music", Switch = "On"},
	{Name = "Sound effects", Switch = "On"},
	{Name = "Screen shake", Switch = "Off"},
}
const THEMES : {[string] : ThemeColors} = {
	Dark = {
		Window = Color3.fromHex("#181818"),
		Surface = Color3.fromHex("#202020"),
		Title = Color3.fromHex("#e6e6e6"),
		Label = Color3.fromHex("#c2c2c2"),
		Primary = Color3.fromHex("#e6e6e6"),
		PrimaryText = Color3.fromHex("#121212"),
		Secondary = Color3.fromHex("#2c2c2c"),
		On = Color3.fromHex("#e6e6e6"),
		Off = Color3.fromHex("#3a3a3a"),
	},
	Light = {
		Window = Color3.fromHex("#f4f4f4"),
		Surface = Color3.fromHex("#ffffff"),
		Title = Color3.fromHex("#121212"),
		Label = Color3.fromHex("#4a4a4a"),
		Primary = Color3.fromHex("#121212"),
		PrimaryText = Color3.fromHex("#ffffff"),
		Secondary = Color3.fromHex("#e2e2e2"),
		On = Color3.fromHex("#121212"),
		Off = Color3.fromHex("#cfcfcf"),
	},
	Paper = {
		Window = Color3.fromHex("#efe6d6"),
		Surface = Color3.fromHex("#f8f1e4"),
		Title = Color3.fromHex("#3b2f22"),
		Label = Color3.fromHex("#6b5a46"),
		Primary = Color3.fromHex("#8a4b2a"),
		PrimaryText = Color3.fromHex("#f8f1e4"),
		Secondary = Color3.fromHex("#e3d6bf"),
		On = Color3.fromHex("#8a4b2a"),
		Off = Color3.fromHex("#d3c4aa"),
	},
}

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

Themes.Title = "Themes"
Themes.Features = {"StyleSheet", "Tags", "New"}
Themes.Code = [[
local Light = Seam.StyleSheet.new()

Light:Style("Frame")({BackgroundColor3 = WINDOW})
Light:Style("@Title")({TextColor3 = INK})
Light:Style("Label$")({TextColor3 = GREY})
Light:Style("#Primary")({
	BackgroundColor3 = INK,
	TextColor3 = WHITE,
})

local Themes = Seam.StyleSheet.group({
	Dark = Dark,
	Light = Light,
	Paper = Paper,
})

local Window = Scope:New("Frame", {
	[Themes] = "Dark",

	[Children] = {
		Scope:New("TextButton", {
			Name = "SaveButton",
			[Tags] = {"Primary"},
		}),
	},
})

-- Restyle the whole window at once
Themes(Window, "Light")
]]

-- Selectors: a class name, @ for an exact name, Name$ for a name suffix, # for a tag
local function CreateSheet(colors : ThemeColors)
	local Sheet = Seam.StyleSheet.new()

	Sheet:Style("Frame")({BackgroundColor3 = colors.Window})
	Sheet:Style("Row$")({BackgroundColor3 = colors.Surface})
	Sheet:Style("@Title")({TextColor3 = colors.Title})
	Sheet:Style("Label$")({TextColor3 = colors.Label})
	Sheet:Style("#Primary")({BackgroundColor3 = colors.Primary, TextColor3 = colors.PrimaryText})
	Sheet:Style("#Secondary")({BackgroundColor3 = colors.Secondary, TextColor3 = colors.Title})
	Sheet:Style("#On")({BackgroundColor3 = colors.On})
	Sheet:Style("#Off")({BackgroundColor3 = colors.Off})

	return Sheet
end

local function CreateSettingRow(scope : any, index : number, name : string, switchTag : string)
	return scope:New("Frame", {
		Name = `{name}Row`,
		LayoutOrder = index + 1,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		BorderSizePixel = 0,

		[Seam.Children] = {
			Text(scope, {
				Name = `{name}Label`,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 20, 0.5, 0),
				Text = name,
				TextSize = 20,
			}),

			scope:New("Frame", {
				Name = "Switch",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -20, 0.5, 0),
				Size = UDim2.fromOffset(52, 26),
				BorderSizePixel = 0,

				[Seam.Tags] = {switchTag},
			}),
		},
	})
end

local function CreateButton(scope : any, name : string, text : string, tag : string)
	return scope:New("TextButton", {
		Name = name,
		Size = UDim2.fromOffset(150, 48),
		AutoButtonColor = false,
		BorderSizePixel = 0,
		FontFace = Font.new(Palette.BodyFont.Family, Enum.FontWeight.Heavy),
		Text = text,
		TextSize = 18,

		[Seam.Tags] = {tag},
	})
end

function Themes.Play(scope : any, stage : Frame)
	local Sheets = {}
	local Rows = {
		scope:New("UIListLayout", {
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),

		scope:New("UIPadding", {
			PaddingTop = UDim.new(0, 28),
			PaddingBottom = UDim.new(0, 28),
			PaddingLeft = UDim.new(0, 28),
			PaddingRight = UDim.new(0, 28),
		}),

		Text(scope, {
			Name = "Title",
			LayoutOrder = 1,
			FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
			Text = "Settings",
			TextSize = 34,
		}),
	}

	for name, colors in THEMES do
		Sheets[name] = CreateSheet(colors)
		scope:AddObject(Sheets[name])
	end

	local ThemeGroup = Seam.StyleSheet.group(Sheets)
	local CurrentTheme = scope:Value("Dark")

	for index, setting in SETTINGS do
		table.insert(Rows, CreateSettingRow(scope, index, setting.Name, setting.Switch))
	end

	table.insert(Rows, scope:New("Frame", {
		Name = "Buttons",
		LayoutOrder = #SETTINGS + 2,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 12),
			}),

			CreateButton(scope, "SaveButton", "Save", "Primary"),
			CreateButton(scope, "CancelButton", "Cancel", "Secondary"),
		},
	}))

	local Window = scope:New("Frame", {
		Name = "Window",
		Position = UDim2.fromOffset(MARGIN, TOP),
		Size = UDim2.new(0.62, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
		Parent = stage,

		[ThemeGroup] = "Dark",
		[Seam.Children] = Rows,
	})

	Text(scope, {
		Name = "ThemeName",
		Position = UDim2.new(0.62, MARGIN + 32, 0, TOP),
		FontFace = Palette.CodeFont,
		TextSize = 16,
		TextColor3 = Palette.Muted,
		Parent = stage,

		Text = scope:Computed(function(use)
			return `Themes(Window, "{use(CurrentTheme)}")`
		end),
	})

	for _, themeName in THEME_ORDER do
		Timeline.Wait(SWITCH_INTERVAL)
		CurrentTheme:Set(themeName)
		ThemeGroup(Window, themeName)
	end

	Timeline.Wait(SWITCH_INTERVAL)
end

return Themes
