local ComponentsAndScopes = {}

-- Types
type WidgetProperties = {
	Index : number,
	Alive : any,
	Parent : Instance,
}

-- Constants
const MARGIN = 64
const TOP = 56
const WIDGET_SIZE = 96
const WIDGET_GAP = 16
const WIDGET_COUNT = 12
const COLUMNS = 4
const SPAWN_DELAY = 0.12
const WOBBLE_SPEED = 4
const WOBBLE_ANGLE = 6
const SINGLE_DESTROYS = {3, 7, 10}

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

ComponentsAndScopes.Title = "Components and scopes"
ComponentsAndScopes.Features = {"Scope", "InnerScope", "Rendered", "Spring"}
ComponentsAndScopes.Code = [[
-- A component is a function that takes a scope
local function Widget(scope, properties)
	local Size = scope:Spring(0, 20, 0.5)
	local Wobble = scope:Rendered(function()
		return math.sin(os.clock() * 4 + properties.Index) * 6
	end)

	Size:SetTarget(1)

	return scope:New("Frame", {
		Rotation = Wobble,
		Parent = properties.Parent,

		[Children] = {
			scope:New("UIScale", {Scale = Size}),
		},
	})
end

local Widgets = {}

for index = 1, 12 do
	Widgets[index] = Scope:InnerScope()
	Widget(Widgets[index], {Index = index, Parent = Grid})
end

Widgets[3]:Destroy() -- only this widget goes
Scope:CleanInnerScopes() -- every widget, in one call
]]

local function Widget(scope : any, properties : WidgetProperties)
	local Size = scope:Spring(0, 20, 0.5)
	local Wobble = scope:Rendered(function()
		return math.sin(os.clock() * WOBBLE_SPEED + properties.Index) * WOBBLE_ANGLE
	end)
	local Alive = properties.Alive

	Alive:Set(Alive:Get() + 1)

	scope:AddObject(function()
		Alive:Set(Alive:Get() - 1)
	end)

	Size:SetTarget(1)

	return scope:New("Frame", {
		Name = `Widget{properties.Index}`,
		LayoutOrder = properties.Index,
		BackgroundColor3 = Palette.Surface,
		BorderSizePixel = 0,
		Rotation = Wobble,
		Parent = properties.Parent,

		[Seam.Children] = {
			scope:New("UIScale", {
				Scale = Size,
			}),

			scope:New("UIStroke", {
				Color = Palette.Divider,
				Thickness = 1,
			}),

			Text(scope, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = tostring(properties.Index),
				TextSize = 32,
				TextColor3 = Palette.Heading,
			}),
		},
	})
end

local function SpawnWidgets(widgetsScope : any, widgets : {any}, alive : any, grid : Frame)
	for index = 1, WIDGET_COUNT do
		widgets[index] = widgetsScope:InnerScope()

		Widget(widgets[index], {
			Index = index,
			Alive = alive,
			Parent = grid,
		})

		Timeline.Wait(SPAWN_DELAY)
	end
end

function ComponentsAndScopes.Play(scope : any, stage : Frame)
	local WidgetsScope = scope:InnerScope()
	local Widgets = {}
	local Alive = scope:Value(0)

	local Grid = scope:New("Frame", {
		Name = "Grid",
		Position = UDim2.fromOffset(MARGIN, TOP),
		Size = UDim2.fromOffset(COLUMNS * (WIDGET_SIZE + WIDGET_GAP), 3 * (WIDGET_SIZE + WIDGET_GAP)),
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIGridLayout", {
				CellSize = UDim2.fromOffset(WIDGET_SIZE, WIDGET_SIZE),
				CellPadding = UDim2.fromOffset(WIDGET_GAP, WIDGET_GAP),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		},
	})

	Text(scope, {
		Name = "Alive",
		Position = UDim2.fromOffset(MARGIN + COLUMNS * (WIDGET_SIZE + WIDGET_GAP) + 40, TOP),
		FontFace = Palette.CodeFont,
		TextSize = 18,
		TextColor3 = Palette.Body,
		Parent = stage,

		Text = scope:Computed(function(use)
			return `Inner scopes alive: {use(Alive)}`
		end),
	})

	Timeline.Wait(0.6)
	SpawnWidgets(WidgetsScope, Widgets, Alive, Grid)
	Timeline.Wait(1.2)

	for _, index in SINGLE_DESTROYS do
		Widgets[index]:Destroy()
		Timeline.Wait(0.7)
	end

	Timeline.Wait(0.6)
	WidgetsScope:CleanInnerScopes()
	Timeline.Wait(1.4)

	SpawnWidgets(WidgetsScope, Widgets, Alive, Grid)
	Timeline.Wait(2)
end

return ComponentsAndScopes
