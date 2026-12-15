local Outro = {}

-- Constants
const MARGIN = 64
const TOP = 56
const CHIP_DELAY = 0.06
const CHIP_GAP = 10
const CHIP_TEXT_SIZE = 22
const INSTALL_COMMAND = "pesde add miagobble/seam"
const HOLD_TIME = 6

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

Outro.Title = "Seam"
Outro.Features = {}
Outro.IsBare = true
Outro.Code = [[
-- pesde add miagobble/seam
local Seam = require(Packages.Seam)
local Scope = Seam.Scope(Seam)

local Clicks = Scope:Value(0)
local Size = Scope:Spring(UDim2.fromOffset(200, 60), 20, 0.4)

Scope:New("TextButton", {
	Size = Size,
	Text = Scope:Computed(function(use)
		return `Clicked {use(Clicks)} times`
	end),

	[OnEvent "Activated"] = function()
		Clicks:Set(Clicks:Get() + 1)
		Size:SetVelocity(UDim2.fromOffset(300, 90))
	end,

	Parent = Screen,
})

-- That's it. Have fun!
]]

-- Every feature the tour showed, in the order it first appeared
local function GetFeatures(scenes : {any}) : {string}
	local Features = {}
	local IsListed = {}

	for _, scene in scenes do
		for _, feature in scene.Features do
			if IsListed[feature] then
				continue
			end

			IsListed[feature] = true
			table.insert(Features, feature)
		end
	end

	return Features
end

-- Pops in with a spring once isShown turns on
local function CreatePoppingChip(scope : any, parent : Frame, feature : string, index : number, isShown : any)
	return Chip(scope, {
		Name = feature,
		LayoutOrder = index,
		Text = feature,
		TextSize = CHIP_TEXT_SIZE,
		Parent = parent,

		[Seam.Children] = {
			scope:New("UIScale", {
				Scale = scope:Spring(scope:Computed(function(use)
					return if use(isShown) then 1 else 0
				end), 22, 0.5),
			}),
		},
	})
end

local function CreateFade(scope : any, isShown : any)
	return scope:Tween(scope:Computed(function(use)
		return if use(isShown) then 0 else 1
	end), TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
end

function Outro.Play(scope : any, stage : Frame, scenes : {any})
	local Features = GetFeatures(scenes)
	local ChipsShown = {}
	local IsClosingShown = scope:Value(false)

	local ClosingRise = scope:Spring(scope:Computed(function(use)
		return if use(IsClosingShown) then 0 else 40
	end), 16, 0.7)

	local Wall = scope:New("Frame", {
		Name = "Features",
		LayoutOrder = 2,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Wraps = true,
				Padding = UDim.new(0, CHIP_GAP),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		},
	})

	for index, feature in Features do
		local IsShown = scope:Value(false)

		table.insert(ChipsShown, IsShown)
		CreatePoppingChip(scope, Wall, feature, index, IsShown)
	end

	scope:New("Frame", {
		Name = "Summary",
		Position = UDim2.fromOffset(MARGIN, TOP),
		Size = UDim2.new(1, -MARGIN * 2, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				Padding = UDim.new(0, 20),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			Text(scope, {
				Name = "Heading",
				LayoutOrder = 1,
				Text = "EVERYTHING YOU JUST SAW",
				TextSize = 16,
				TextColor3 = Palette.Muted,
			}),

			Wall,
		},
	})

	scope:New("Frame", {
		Name = "Closing",
		AnchorPoint = Vector2.new(0, 1),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = stage,

		Position = scope:Computed(function(use)
			return UDim2.new(0, MARGIN, 1, use(ClosingRise) - MARGIN)
		end),

		[Seam.Children] = {
			scope:New("UIListLayout", {
				Padding = UDim.new(0, 14),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),

			Text(scope, {
				Name = "Name",
				LayoutOrder = 1,
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = "Seam",
				TextSize = 96,
				TextColor3 = Palette.Heading,
				TextTransparency = CreateFade(scope, IsClosingShown),
			}),

			Text(scope, {
				Name = "Call",
				LayoutOrder = 2,
				FontFace = Palette.HeadingFont,
				Text = "It takes just a moment to try.",
				TextSize = 30,
				TextTransparency = CreateFade(scope, IsClosingShown),
			}),

			Chip(scope, {
				Name = "Install",
				LayoutOrder = 3,
				Text = INSTALL_COMMAND,
				TextSize = 20,
				TextTransparency = CreateFade(scope, IsClosingShown),
				BackgroundTransparency = CreateFade(scope, IsClosingShown),
			}),
		},
	})

	Timeline.Wait(0.6)

	for _, isShown in ChipsShown do
		isShown:Set(true)
		Timeline.Wait(CHIP_DELAY)
	end

	Timeline.Wait(1.6)
	IsClosingShown:Set(true)
	Timeline.Wait(HOLD_TIME)
end

return Outro
