local LoadingStates = {}

-- Types
type Card = {
	Title : string,
	Result : string,
	LoadTime : number,
	FailsFirst : boolean,
}

-- Constants
const MARGIN = 64
const TOP = 56
const CARD_WIDTH = 0.27
const CARD_HEIGHT = 240
const CARD_GAP = 0.025
const SPINNER_SIZE = 28
const SPIN_SPEED = 300
const RETRY_DELAY = 1.6
const CARDS : {Card} = {
	{Title = "Profile", Result = "Level 42", LoadTime = 1.2, FailsFirst = false},
	{Title = "Leaderboard", Result = "#3 of 1,204", LoadTime = 2.4, FailsFirst = false},
	{Title = "Shop", Result = "12 offers", LoadTime = 1.8, FailsFirst = true},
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

LoadingStates.Title = "Loading states"
LoadingStates.Features = {"Resource", "Rendered", "Computed"}
LoadingStates.Code = [[
local Profile = Scope:Resource(function()
	return FetchProfile() -- yields until the data arrives
end)

local Spin = Scope:Rendered(function()
	return os.clock() * 300 % 360
end)

Scope:New("TextLabel", {
	Text = Scope:Computed(function(use)
		local Data = use(Profile)
		local Status = Profile:GetStatus()

		if Status == "Loading" then
			return "Loading"
		elseif Status == "Error" then
			return `Failed: {Profile:GetError()}`
		end

		return `Level {Data.Level}`
	end),
})

Profile:Refresh() -- try again
]]

local function LoadCard(card : Card, attempt : number)
	Timeline.Wait(card.LoadTime)

	if card.FailsFirst and attempt == 1 then
		error("Request timed out", 0)
	end

	return card.Result
end

local function GetStatusText(status : string, resource : any)
	if status == "Loading" then
		return "Loading"
	elseif status == "Error" then
		return `Failed: {resource:GetError()}`
	end

	return "Ready"
end

local function CreateCard(scope : any, stage : Frame, index : number, card : Card, spin : any)
	local Attempts = 0
	local Load = scope:Resource(function()
		Attempts += 1

		return LoadCard(card, Attempts)
	end)

	local Status = scope:Computed(function(use)
		use(Load)

		return Load:GetStatus()
	end)

	scope:New("Frame", {
		Name = card.Title,
		Position = UDim2.new((index - 1) * (CARD_WIDTH + CARD_GAP), MARGIN, 0, TOP),
		Size = UDim2.new(CARD_WIDTH, 0, 0, CARD_HEIGHT),
		BackgroundColor3 = Palette.Surface,
		BorderSizePixel = 0,
		Parent = stage,

		[Seam.Children] = {
			scope:New("UIPadding", {
				PaddingTop = UDim.new(0, 24),
				PaddingLeft = UDim.new(0, 24),
				PaddingRight = UDim.new(0, 24),
			}),

			Text(scope, {
				Name = "Title",
				Text = card.Title:upper(),
				TextSize = 14,
				TextColor3 = Palette.Muted,
			}),

			scope:New("Frame", {
				Name = "Spinner",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, 110),
				Size = UDim2.fromOffset(SPINNER_SIZE, SPINNER_SIZE),
				BackgroundTransparency = 1,
				Rotation = spin,

				Visible = scope:Computed(function(use)
					return use(Status) == "Loading"
				end),

				[Seam.Children] = {
					scope:New("UIStroke", {
						Color = Palette.Heading,
						Thickness = 3,
					}),
				},
			}),

			Text(scope, {
				Name = "Result",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(0, 110),
				FontFace = Font.new(Palette.HeadingFont.Family, Enum.FontWeight.Bold),
				TextSize = 34,
				TextColor3 = Palette.Heading,

				Text = scope:Computed(function(use)
					return use(Load) or ""
				end),
			}),

			Text(scope, {
				Name = "Status",
				Position = UDim2.new(0, 0, 0, CARD_HEIGHT - 64),
				Size = UDim2.new(1, 0, 0, 20),
				AutomaticSize = Enum.AutomaticSize.None,
				FontFace = Palette.CodeFont,
				TextSize = 15,

				Text = scope:Computed(function(use)
					return GetStatusText(use(Status), Load)
				end),

				TextColor3 = scope:Computed(function(use)
					return if use(Status) == "Error" then Color3.fromHex("#ff6e6e") else Palette.Body
				end),
			}),
		},
	})

	return Load
end

function LoadingStates.Play(scope : any, stage : Frame)
	local Spin = scope:Rendered(function()
		return os.clock() * SPIN_SPEED % 360
	end)
	local Loads = {}

	for index, card in CARDS do
		Loads[index] = CreateCard(scope, stage, index, card, Spin)
	end

	Timeline.Wait(CARDS[3].LoadTime + RETRY_DELAY)

	Loads[3]:Refresh()
	Timeline.Wait(CARDS[3].LoadTime + 3)
end

return LoadingStates
