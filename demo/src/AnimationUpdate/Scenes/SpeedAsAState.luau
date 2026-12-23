local SpeedAsAState = {}

-- Constants
const CARD_COUNT = 5
const CARD_DELAY = 0.05
const CARD_SIZE = Vector2.new(190, 250)
const CARD_TOP = 0.3
const TRAVEL = 340 -- Pixels to each side of the middle
const TILT_PER_SPEED = 1 / 60
const MAX_TILT = 35
const STRETCH_PER_SPEED = 1 / 40
const METER_TOP = 0.6
const METER_WIDTH = 500
const FASTEST = 2800 -- The speed that fills the meter, in pixels per second
const TARGETS = {1, -1, 0.4, -0.7, 1, -1, 0.6, 0}
const MOVE_INTERVAL = 1.1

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

SpeedAsAState.Title = "Measure how fast a state changes"
SpeedAsAState.Features = {"Derivative", "Spring", "Delay"}
SpeedAsAState.Code = [[
local X = Scope:Spring(0, 11, 0.55)
local Speed = Scope:Derivative(X) -- Pixels per second

Scope:New("Frame", {
	Position = Scope:Computed(function(use)
		return UDim2.new(0.5, use(X), 0.3, 0)
	end),

	Rotation = Scope:Computed(function(use)
		return math.clamp(use(Speed) / 60, -35, 35)
	end),

	Size = Scope:Computed(function(use)
		local Extra = math.abs(use(Speed)) / 40

		return UDim2.fromOffset(190 + Extra, 250 - Extra)
	end),
})

X:SetTarget(340)
]]

local function CreateCard(scope : any, stage : Frame, index : number, x : any, speed : any)
	local CardX = scope:Delay(x, index * CARD_DELAY)
	local CardSpeed = scope:Delay(speed, index * CARD_DELAY)

	scope:New("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Palette.Heading:Lerp(Palette.Background, index / CARD_COUNT),
		BorderSizePixel = 0,
		ZIndex = CARD_COUNT - index,
		Parent = stage,

		Position = scope:Computed(function(use)
			return UDim2.new(0.5, use(CardX), CARD_TOP, 0)
		end),

		Rotation = scope:Computed(function(use)
			return math.clamp(use(CardSpeed) * TILT_PER_SPEED, -MAX_TILT, MAX_TILT)
		end),

		Size = scope:Computed(function(use)
			local Stretch = math.abs(use(CardSpeed)) * STRETCH_PER_SPEED

			return UDim2.fromOffset(CARD_SIZE.X + Stretch, CARD_SIZE.Y - Stretch)
		end),
	})
end

local function CreateMeter(scope : any, stage : Frame, speed : any)
	scope:New("Frame", {
		Name = "Meter",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, METER_TOP),
		Size = UDim2.fromOffset(METER_WIDTH, 10),
		BackgroundColor3 = Palette.Chip,
		BorderSizePixel = 0,
		Parent = stage,

		[Seam.Children] = {
			scope:New("Frame", {
				Name = "Fill",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				BackgroundColor3 = Palette.Heading,
				BorderSizePixel = 0,

				Size = scope:Computed(function(use)
					return UDim2.fromScale(math.min(math.abs(use(speed)) / FASTEST, 1), 1)
				end),
			}),

			Text(scope, {
				Name = "Speed",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 26),
				FontFace = Palette.CodeFont,
				TextColor3 = Palette.Muted,

				Text = scope:Computed(function(use)
					return `{math.round(use(speed))} px/s`
				end),
			}),
		},
	})
end

function SpeedAsAState.Play(scope : any, stage : Frame)
	local X = scope:Spring(0, 11, 0.55)
	local Speed = scope:Derivative(X)

	for index = 0, CARD_COUNT - 1 do
		CreateCard(scope, stage, index, X, Speed)
	end

	CreateMeter(scope, stage, Speed)
	Timeline.Wait(0.4)

	for _, target in TARGETS do
		X:SetTarget(target * TRAVEL)
		Timeline.Wait(MOVE_INTERVAL)
	end
end

return SpeedAsAState
