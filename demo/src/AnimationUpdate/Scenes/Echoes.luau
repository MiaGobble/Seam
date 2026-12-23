local Echoes = {}

-- Constants
const ECHO_COUNT = 16
const ECHO_DELAY = 0.035
const LARGEST_SIZE = 64
const SMALLEST_SIZE = 14
const TURN = 90 -- How far the squares turn with each move
const TARGETS = {
	UDim2.fromScale(0.84, 0.14),
	UDim2.fromScale(0.74, 0.58),
	UDim2.fromScale(0.2, 0.54),
	UDim2.fromScale(0.5, 0.12),
	UDim2.fromScale(0.88, 0.5),
	UDim2.fromScale(0.14, 0.18),
	UDim2.fromScale(0.62, 0.6),
	UDim2.fromScale(0.3, 0.12),
}
const START_POSITION = UDim2.fromScale(0.16, 0.2)
const HEIGHT = 0.72 -- The part of the stage above the caption
const MOVE_INTERVAL = 0.95

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local Modules = script.Parent.Parent
local Palette = require(Data.Palette)
local Timeline = require(Modules.Timeline)

Echoes.Title = "Delay a state"
Echoes.Features = {"Delay", "Spring", "Computed"}
Echoes.Code = [[
local Position = Scope:Spring(START, 10, 0.55)
local Angle = Scope:Spring(0, 10, 0.55)

for index = 0, 16 do
	Scope:New("Frame", {
		Position = Scope:Delay(Position, index * 0.035),
		Rotation = Scope:Delay(Angle, index * 0.035),
		BackgroundTransparency = index / 17,
	})
end

Position:SetTarget(UDim2.fromScale(0.84, 0.14))
Angle:SetTarget(90)
]]

local function CreateTrail(scope : any, stage : Frame, position : any, angle : any, color : Color3)
	for index = 0, ECHO_COUNT do
		local Fade = index / (ECHO_COUNT + 1)
		local Size = LARGEST_SIZE + (SMALLEST_SIZE - LARGEST_SIZE) * Fade

		scope:New("Frame", {
			Name = "Echo",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = scope:Delay(position, index * ECHO_DELAY),
			Rotation = scope:Delay(angle, index * ECHO_DELAY),
			Size = UDim2.fromOffset(Size, Size),
			BackgroundColor3 = color,
			BackgroundTransparency = Fade,
			BorderSizePixel = 0,
			ZIndex = ECHO_COUNT - index + 1,
			Parent = stage,
		})
	end
end

function Echoes.Play(scope : any, stage : Frame)
	local Position = scope:Spring(START_POSITION, 10, 0.55)
	local Angle = scope:Spring(0, 10, 0.55)

	local MirroredPosition = scope:Computed(function(use)
		local Current = use(Position)

		return UDim2.fromScale(1 - Current.X.Scale, HEIGHT - Current.Y.Scale)
	end)

	local MirroredAngle = scope:Computed(function(use)
		return -use(Angle)
	end)

	CreateTrail(scope, stage, MirroredPosition, MirroredAngle, Palette.Muted)
	CreateTrail(scope, stage, Position, Angle, Palette.Heading)
	Timeline.Wait(0.4)

	for index, target in TARGETS do
		Position:SetTarget(target)
		Angle:SetTarget(index * TURN)
		Timeline.Wait(MOVE_INTERVAL)
	end
end

return Echoes
