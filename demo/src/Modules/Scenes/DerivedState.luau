local DerivedState = {}

-- Constants
const MARGIN = 64
const ROW_HEIGHT = 92
const TOP = 56
const BAR_MAX = 20
const LOG_LINE_FADE = TweenInfo.new(0.4)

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

DerivedState.Title = "Derived state"
DerivedState.Features = {"Value", "Computed", "Effect", "Batch"}
DerivedState.Code = [[
local Strength = Scope:Value(12)
local Gear = Scope:Value(8)
local Level = Scope:Value(3)

local Damage = Scope:Computed(function(use)
	local Base = use(Strength) + use(Gear)
	return math.floor(Base * (1 + use(Level) / 10))
end)

-- Runs now, then again whenever Damage changes
Scope:Effect(function(use)
	print(`Damage → {use(Damage)}`)
end)

Strength:Set(18) -- the effect runs
Gear:Set(14) -- and again
Level:Set(5) -- and again

Seam.Batch(function()
	Strength:Set(9) -- three writes,
	Gear:Set(4)
	Level:Set(1) -- one run
end)
]]

local function CreateNumber(scope : any, value : any)
	local Shown = scope:Spring(value, 16, 1)

	return scope:Computed(function(use)
		return tostring(math.round(use(Shown)))
	end)
end

local function CreateInputRow(scope : any, stage : Frame, index : number, name : string, value : any)
	local RowTop = TOP + (index - 1) * ROW_HEIGHT

	Text(scope, {
		Name = `{name}Label`,
		Position = UDim2.fromOffset(MARGIN, RowTop),
		Text = name,
		TextColor3 = Palette.Muted,
		Parent = stage,
	})

	Text(scope, {
		Name = `{name}Value`,
		Position = UDim2.fromOffset(MARGIN + 140, RowTop - 10),
		FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
		TextSize = 36,
		TextColor3 = Palette.Heading,
		Text = CreateNumber(scope, value),
		Parent = stage,
	})

	local Fill = scope:Spring(scope:Computed(function(use)
		return math.clamp(use(value) / BAR_MAX, 0, 1)
	end), 14, 0.7)

	scope:New("Frame", {
		Name = `{name}Bar`,
		Position = UDim2.fromOffset(MARGIN, RowTop + 44),
		Size = UDim2.new(0.42, 0, 0, 6),
		BackgroundColor3 = Palette.Chip,
		BorderSizePixel = 0,
		Parent = stage,

		[Seam.Children] = {
			scope:New("Frame", {
				BackgroundColor3 = Palette.Heading,
				BorderSizePixel = 0,

				Size = scope:Computed(function(use)
					return UDim2.fromScale(use(Fill), 1)
				end),
			}),
		},
	})
end

local function AddLogLine(scope : any, log : Frame, order : number, text : string, color : Color3)
	local Transparency = scope:Value(1)

	Text(scope, {
		Name = `Line{order}`,
		LayoutOrder = -order,
		FontFace = Palette.CodeFont,
		Text = text,
		TextColor3 = color,
		TextTransparency = scope:Tween(Transparency, LOG_LINE_FADE),
		Parent = log,
	})

	Transparency:Set(0)
end

function DerivedState.Play(scope : any, stage : Frame)
	local Strength = scope:Value(12)
	local Gear = scope:Value(8)
	local Level = scope:Value(3)
	local LineCount = 0

	local Damage = scope:Computed(function(use)
		local Base = use(Strength) + use(Gear)

		return math.floor(Base * (1 + use(Level) / 10))
	end)

	CreateInputRow(scope, stage, 1, "Strength", Strength)
	CreateInputRow(scope, stage, 2, "Gear", Gear)
	CreateInputRow(scope, stage, 3, "Level", Level)

	Text(scope, {
		Name = "DamageLabel",
		Position = UDim2.fromOffset(MARGIN, TOP + ROW_HEIGHT * 3 + 16),
		Text = "Damage",
		TextColor3 = Palette.Muted,
		Parent = stage,
	})

	Text(scope, {
		Name = "Damage",
		Position = UDim2.fromOffset(MARGIN, TOP + ROW_HEIGHT * 3 + 40),
		FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
		TextSize = 96,
		TextColor3 = Palette.Heading,
		Text = CreateNumber(scope, Damage),
		Parent = stage,
	})

	local Log = scope:New("Frame", {
		Name = "EffectLog",
		Position = UDim2.new(0.58, 0, 0, TOP),
		Size = UDim2.new(0.38, 0, 0, ROW_HEIGHT * 4),
		BackgroundColor3 = Palette.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			scope:New("UIPadding", {
				PaddingTop = UDim.new(0, 20),
				PaddingLeft = UDim.new(0, 20),
			}),
		},
	})

	scope:Effect(function(use)
		LineCount += 1
		AddLogLine(scope, Log, LineCount, `Effect: Damage → {use(Damage)}`, Palette.Heading)
	end)

	Timeline.Wait(1.4)

	Strength:Set(18)
	Timeline.Wait(0.9)
	Gear:Set(14)
	Timeline.Wait(0.9)
	Level:Set(5)
	Timeline.Wait(1.8)

	LineCount += 1
	AddLogLine(scope, Log, LineCount, "Batch(...)", Palette.Muted)
	Timeline.Wait(0.6)

	Seam.Batch(function()
		Strength:Set(9)
		Gear:Set(4)
		Level:Set(1)
	end)

	Timeline.Wait(3)
end

return DerivedState
