local Variety = {}

-- Constants
const SQUARE_COUNT = 12
const SQUARE_SIZE = 28
const SQUARE_GAP = 44
const TOP = 0.08
const COLUMN_TOP = 44
const COLUMN_STARTS = {0.06, 0.38, 0.7}
const COLUMN_WIDTH = 0.2
const TURN = 180
const TWEEN_INFO = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
const MOVES = 7
const MOVE_INTERVAL = 1.4

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local Modules = script.Parent.Parent
local Components = Modules.Components
local Palette = require(Data.Palette)
local Timeline = require(Modules.Timeline)
local Text = require(Components.Text)

Variety.Title = "Randomize springs and tweens"
Variety.Features = {"RandomizeSpeed", "RandomizeDampening", "RandomizeTime"}
Variety.Code = [[
local Goal = Scope:Value(0)

for index = 1, 12 do
	-- 0.4 is up to 40% slower or faster
	local Bouncy = Scope:Spring(Goal, 14, 0.5)
		:RandomizeSpeed(0.4)
		:RandomizeDampening(0.4)

	local Eased = Scope:Tween(Goal, TweenInfo.new(0.6))
		:RandomizeTime(0.5)

	CreateSquare(index, Bouncy)
	CreateSquare(index, Eased)
end

Goal:Set(1)
]]

local function CreateColumn(scope : any, stage : Frame, start : number, label : string, createMotion : () -> any)
	Text(scope, {
		Name = `{label}Label`,
		Position = UDim2.fromScale(start, TOP),
		FontFace = Palette.CodeFont,
		Text = label,
		TextSize = 16,
		TextColor3 = Palette.Muted,
		Parent = stage,
	})

	for index = 1, SQUARE_COUNT do
		local Offset = COLUMN_TOP + (index - 1) * SQUARE_GAP
		local Motion = createMotion()

		scope:New("Frame", {
			Name = "Square",
			Size = UDim2.fromOffset(SQUARE_SIZE, SQUARE_SIZE),
			Position = scope:Lerp(Motion, UDim2.new(start, 0, TOP, Offset), UDim2.new(start + COLUMN_WIDTH, 0, TOP, Offset)),
			Rotation = scope:Lerp(Motion, 0, TURN),
			BackgroundColor3 = scope:Lerp(Motion, Palette.Muted, Palette.Heading),
			BorderSizePixel = 0,
			Parent = stage,
		})
	end
end

function Variety.Play(scope : any, stage : Frame)
	local Goal = scope:Value(0)

	CreateColumn(scope, stage, COLUMN_STARTS[1], "Spring", function()
		return scope:Spring(Goal, 14, 0.5)
	end)

	CreateColumn(scope, stage, COLUMN_STARTS[2], "Randomized spring", function()
		return scope:Spring(Goal, 14, 0.5):RandomizeSpeed(0.4):RandomizeDampening(0.4)
	end)

	CreateColumn(scope, stage, COLUMN_STARTS[3], "Randomized tween", function()
		return scope:Tween(Goal, TWEEN_INFO):RandomizeTime(0.5)
	end)

	Timeline.Wait(0.5)

	for move = 1, MOVES do
		Goal:Set(move % 2)
		Timeline.Wait(MOVE_INTERVAL)
	end
end

return Variety
