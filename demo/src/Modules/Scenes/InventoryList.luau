local InventoryList = {}

-- Types
type Item = {
	Name : string,
	Count : any,
	IsShown : any,
	IsLeaving : any,
}

-- Constants
const MARGIN = 64
const TOP = 56
const ROW_HEIGHT = 64
const ROW_GAP = 8
const LEAVE_TIME = 0.35
const TOAST_LIFETIME = 2.4
const SWATCHES = {
	Color3.fromHex("#e6e6e6"),
	Color3.fromHex("#9a9a9a"),
	Color3.fromHex("#5c5c5c"),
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

InventoryList.Title = "Lists that keep their place"
InventoryList.Features = {"ForPairs", "Children", "Destroyed", "Lifetime"}
InventoryList.Code = [[
local Items = Scope:Value({})

-- Only new or changed keys build a row.
-- Rows for unchanged keys are kept as they are.
local Rows = Scope:ForPairs(Items, function(_, id, item)
	return Scope:New("Frame", {
		LayoutOrder = id,
		Size = Scope:Spring(Scope:Computed(function(use)
			return if use(item.IsLeaving) then CLOSED else OPEN
		end), 18, 0.8),

		[Destroyed] = function()
			Removed:Set(Removed:Get() + 1)
		end,
	})
end)

Scope:New("Frame", {
	[Children] = Rows,
})

-- A toast that cleans itself up
Scope:New("TextLabel", {
	Text = "+ Sword",
	[Lifetime] = 2.4,
})
]]

local function CreateRow(scope : any, id : number, item : Item, removed : any)
	local Height = scope:Spring(scope:Computed(function(use)
		return if use(item.IsShown) and not use(item.IsLeaving) then ROW_HEIGHT else 0
	end), 18, 0.8)

	local ShownCount = scope:Spring(item.Count, 16, 1)

	return scope:New("Frame", {
		Name = item.Name,
		LayoutOrder = id,
		BackgroundColor3 = Palette.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,

		Size = scope:Computed(function(use)
			return UDim2.new(1, 0, 0, use(Height))
		end),

		[Seam.Destroyed] = function()
			removed:Set(removed:Get() + 1)
		end,

		[Seam.Children] = {
			scope:New("Frame", {
				Name = "Swatch",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 20, 0, ROW_HEIGHT / 2),
				Size = UDim2.fromOffset(24, 24),
				BackgroundColor3 = SWATCHES[id % #SWATCHES + 1],
				BorderSizePixel = 0,
			}),

			scope:New("Frame", {
				Name = "Text",
				Position = UDim2.fromOffset(64, 0),
				Size = UDim2.new(1, -84, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,

				[Seam.Children] = {
					scope:New("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					}),

					Text(scope, {
						Name = "Name",
						LayoutOrder = 1,
						Text = item.Name,
						TextSize = 22,
						TextColor3 = Palette.Heading,
					}),

					Text(scope, {
						Name = "Count",
						LayoutOrder = 2,
						FontFace = Palette.CodeFont,
						TextSize = 20,

						Text = scope:Computed(function(use)
							return `×{math.round(use(ShownCount))}`
						end),
					}),
				},
			}),
		},
	})
end

local function ShowToast(scope : any, toasts : Frame, text : string)
	Text(scope, {
		Name = "Toast",
		FontFace = Palette.CodeFont,
		Text = text,
		TextColor3 = Palette.Heading,
		Parent = toasts,

		[Seam.Lifetime] = TOAST_LIFETIME,
	})
end

local function AddItem(scope : any, items : any, toasts : Frame, id : number, name : string, count : number)
	local Item = {
		Name = name,
		Count = scope:Value(count),
		IsShown = scope:Value(false),
		IsLeaving = scope:Value(false),
	}
	local NextItems = table.clone(items:Get())

	NextItems[id] = Item
	items:Set(NextItems)
	Item.IsShown:Set(true)

	ShowToast(scope, toasts, `+ {name}`)
end

local function GiveMore(items : any, id : number, amount : number)
	local Count = items:Get()[id].Count

	Count:Set(Count:Get() + amount)
end

local function RemoveItem(scope : any, items : any, toasts : Frame, id : number)
	local Item = items:Get()[id]
	local NextItems = table.clone(items:Get())

	Item.IsLeaving:Set(true)
	ShowToast(scope, toasts, `- {Item.Name}`)
	Timeline.WaitExact(LEAVE_TIME)

	NextItems[id] = nil
	items:Set(NextItems)
end

function InventoryList.Play(scope : any, stage : Frame)
	local Items = scope:Value({})
	local Removed = scope:Value(0)

	local Rows = scope:ForPairs(Items, function(_use, id, item)
		return CreateRow(scope, id, item, Removed)
	end)

	local List = scope:New("Frame", {
		Name = "Inventory",
		Position = UDim2.fromOffset(MARGIN, TOP),
		Size = UDim2.new(0.5, 0, 0, 420),
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = Rows,
	})

	scope:New("UIListLayout", {
		Padding = UDim.new(0, ROW_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = List,
	})

	local Toasts = scope:New("Frame", {
		Name = "Toasts",
		Position = UDim2.new(0.62, 0, 0, TOP),
		Size = UDim2.new(0.34, 0, 0, 300),
		BackgroundTransparency = 1,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIListLayout", {
				Padding = UDim.new(0, 10),
			}),
		},
	})

	Text(scope, {
		Name = "Removed",
		Position = UDim2.new(0.62, 0, 0, TOP + 320),
		FontFace = Palette.CodeFont,
		TextSize = 16,
		TextColor3 = Palette.Muted,
		Parent = stage,

		Text = scope:Computed(function(use)
			return `Rows destroyed: {use(Removed)}`
		end),
	})

	Timeline.Wait(0.8)

	AddItem(scope, Items, Toasts, 1, "Sword", 1)
	Timeline.Wait(0.7)
	AddItem(scope, Items, Toasts, 2, "Shield", 1)
	Timeline.Wait(0.7)
	AddItem(scope, Items, Toasts, 3, "Potion", 2)
	Timeline.Wait(0.7)
	AddItem(scope, Items, Toasts, 4, "Gem", 5)
	Timeline.Wait(1.2)

	GiveMore(Items, 3, 6)
	Timeline.Wait(1.2)
	RemoveItem(scope, Items, Toasts, 1)
	Timeline.Wait(1)
	GiveMore(Items, 4, 20)
	Timeline.Wait(1)
	AddItem(scope, Items, Toasts, 5, "Map", 1)
	Timeline.Wait(1)
	RemoveItem(scope, Items, Toasts, 2)
	Timeline.Wait(2.5)
end

return InventoryList
