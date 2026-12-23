local PagesThatStay = {}

-- Constants
const MARGIN = 64
const TOP = 56
const TAB_WIDTH = 170
const TAB_HEIGHT = 48
const PAGE_WIDTH = 900
const PAGE_HEIGHT = 420
const PAGE_GAP = 72
const PAGE_SLIDE = 260
const TILE_COUNT = 4
const TILE_SIZE = 180
const TILE_GAP = 24
const TILE_TOP = 176
const TILE_DELAY = 0.05
const TAB_NAMES = {"Home", "Shop", "Quests"}
const VISIT_ORDER = {"Shop", "Quests", "Home", "Shop", "Home", "Quests"}
const VISIT_TIME = 1.35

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

PagesThatStay.Title = "Switch pages with Match"
PagesThatStay.Features = {"Match", "Children", "MapValues"}
PagesThatStay.Code = [[
local Tab = Scope:Value("Home")

local Pages = {
	Home = CreatePage("Home"),
	Shop = CreatePage("Shop"),
	Quests = CreatePage("Quests"),
}

Scope:New("Frame", {
	[Children] = {
		CreateTabs(),
		Scope:Match(Tab, Pages),
	},
})

Tab:Set("Shop") -- Home is unparented
Tab:Set("Home") -- Home is parented again
]]

local function CreateTab(scope : any, name : string, index : number)
	return Text(scope, {
		Name = `{name}Tab`,
		Position = UDim2.fromOffset((index - 1) * TAB_WIDTH, 0),
		Size = UDim2.fromOffset(TAB_WIDTH, TAB_HEIGHT),
		AutomaticSize = Enum.AutomaticSize.None,
		Text = name,
		TextSize = 20,
		TextColor3 = Palette.Heading,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
end

-- Slides under the current tab
local function CreateTabMarker(scope : any, tab : any)
	return scope:New("Frame", {
		Name = "TabMarker",
		Size = UDim2.fromOffset(TAB_WIDTH, TAB_HEIGHT),
		BackgroundColor3 = Palette.Chip,
		BorderSizePixel = 0,

		Position = scope:Spring(scope:Computed(function(use)
			return UDim2.fromOffset((table.find(TAB_NAMES, use(tab)) - 1) * TAB_WIDTH, 0)
		end), 20, 0.6),
	})
end

local function CreateTile(scope : any, index : number, slide : any)
	local Slide = scope:Delay(slide, index * TILE_DELAY)
	local Left = 32 + (index - 1) * (TILE_SIZE + TILE_GAP)

	return scope:New("Frame", {
		Name = "Tile",
		Size = UDim2.fromOffset(TILE_SIZE, TILE_SIZE),
		BackgroundColor3 = Palette.Muted:Lerp(Palette.Heading, index / TILE_COUNT),
		BorderSizePixel = 0,

		Position = scope:Computed(function(use)
			return UDim2.fromOffset(Left, TILE_TOP + use(Slide))
		end),

		Rotation = scope:Computed(function(use)
			return use(Slide) / 10
		end),
	})
end

local function CreatePage(scope : any, name : string, visits : any, slide : any)
	local Tiles = {}

	for index = 1, TILE_COUNT do
		table.insert(Tiles, CreateTile(scope, index, slide))
	end

	return scope:New("Frame", {
		Name = name,
		Size = UDim2.fromOffset(PAGE_WIDTH, PAGE_HEIGHT),
		BackgroundColor3 = Palette.Chip,
		BorderSizePixel = 0,
		ClipsDescendants = true,

		Position = scope:Computed(function(use)
			return UDim2.fromOffset(use(slide), PAGE_GAP)
		end),

		[Seam.Children] = {
			Text(scope, {
				Name = "Heading",
				Position = UDim2.fromOffset(32, 28),
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				Text = name,
				TextSize = 48,
				TextColor3 = Palette.Heading,
			}),

			Text(scope, {
				Name = "Visits",
				Position = UDim2.fromOffset(32, 100),
				TextSize = 22,

				Text = scope:Computed(function(use)
					return `Visits: {use(visits)}`
				end),
			}),

			Tiles,
		},
	})
end

function PagesThatStay.Play(scope : any, stage : Frame)
	local Tab = scope:Value("Home")
	local Visits = scope:MapValues({Home = 1, Shop = 0, Quests = 0})
	local Slides = {}
	local Tabs = {}
	local Pages = {}

	for index, name in TAB_NAMES do
		Slides[name] = scope:Spring(0, 16, 0.6)
		Pages[name] = CreatePage(scope, name, Visits[name], Slides[name])
		table.insert(Tabs, CreateTab(scope, name, index))
	end

	scope:New("Frame", {
		Name = "Menu",
		Position = UDim2.fromOffset(MARGIN, TOP),
		Size = UDim2.new(1, -MARGIN, 0, PAGE_GAP + PAGE_HEIGHT),
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = {
			CreateTabMarker(scope, Tab),
			Tabs,
			scope:Match(Tab, Pages),
		},
	})

	Slides.Home:Set(PAGE_SLIDE)
	Timeline.Wait(VISIT_TIME)

	for _, name in VISIT_ORDER do
		Visits[name]:Set(Visits[name]:Get() + 1)
		Slides[name]:Set(PAGE_SLIDE)
		Tab:Set(name)
		Timeline.Wait(VISIT_TIME)
	end
end

return PagesThatStay
