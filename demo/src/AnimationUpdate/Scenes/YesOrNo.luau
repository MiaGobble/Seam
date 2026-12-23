local YesOrNo = {}

-- Constants
const INPUT_LEFT = 0.1
const RESULT_LEFT = 0.48
const TOP = 0.16
const ROW_HEIGHT = 150
const LIGHT_SIZE = 72
const OFF_SCALE = 0.6
const KICK = 1.5
const CHANGE_TIME = 0.95

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local Modules = script.Parent.Parent
local Components = Modules.Components
local Palette = require(Data.Palette)
local Timeline = require(Modules.Timeline)
local Text = require(Components.Text)

YesOrNo.Title = "Combine states with logic"
YesOrNo.Features = {"And", "Or", "Not", "Match"}
YesOrNo.Code = [[
local HasKey = Scope:Value(false)
local IsNear = Scope:Value(false)
local IsLocked = Scope:Value(true)

local IsUnlocked = Scope:Not(IsLocked)
local CanTry = Scope:Or(HasKey, IsNear)
local CanOpen = Scope:And(HasKey, IsNear, IsUnlocked)

local Turn = Scope:Match(CanOpen, {
	[true] = 180,
	[false] = 0,
})

Scope:New("Frame", {
	Rotation = Scope:Spring(Turn, 14, 0.45),
})

HasKey:Set(true)
]]

local function CreateLight(scope : any, stage : Frame, left : number, row : number, label : string, state : any)
	local Middle = UDim2.new(left, 0, TOP, (row - 1) * ROW_HEIGHT)
	local Progress = scope:Spring(scope:Match(state, {[true] = 1, [false] = 0}), 14, 0.45)
	local Kick = scope:Spring(1, 16, 0.4)

	scope:OnChanged(state, function()
		Kick:Set(KICK)
	end)

	scope:New("Frame", {
		Name = label,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = Middle,
		Rotation = scope:Lerp(Progress, 0, 180),
		BackgroundColor3 = scope:Lerp(Progress, Palette.Chip, Palette.Accent),
		BorderSizePixel = 0,
		Parent = stage,

		Size = scope:Computed(function(use)
			local Size = LIGHT_SIZE * (OFF_SCALE + (1 - OFF_SCALE) * use(Progress)) * use(Kick)

			return UDim2.fromOffset(Size, Size)
		end),
	})

	Text(scope, {
		Name = `{label}Label`,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = scope:Lerp(Progress, Middle + UDim2.fromOffset(LIGHT_SIZE, 0), Middle + UDim2.fromOffset(LIGHT_SIZE + 16, 0)),
		FontFace = Palette.CodeFont,
		Text = label,
		TextSize = 20,
		TextColor3 = scope:Lerp(Progress, Palette.Muted, Palette.Heading),
		Parent = stage,
	})
end

function YesOrNo.Play(scope : any, stage : Frame)
	local HasKey = scope:Value(false)
	local IsNear = scope:Value(false)
	local IsLocked = scope:Value(true)
	local IsUnlocked = scope:Not(IsLocked)

	CreateLight(scope, stage, INPUT_LEFT, 1, "HasKey", HasKey)
	CreateLight(scope, stage, INPUT_LEFT, 2, "IsNear", IsNear)
	CreateLight(scope, stage, INPUT_LEFT, 3, "IsLocked", IsLocked)

	CreateLight(scope, stage, RESULT_LEFT, 1, "Or(HasKey, IsNear)", scope:Or(HasKey, IsNear))
	CreateLight(scope, stage, RESULT_LEFT, 2, "Not(IsLocked)", IsUnlocked)
	CreateLight(scope, stage, RESULT_LEFT, 3, "And(HasKey, IsNear, IsUnlocked)", scope:And(HasKey, IsNear, IsUnlocked))

	Timeline.Wait(CHANGE_TIME)
	HasKey:Set(true)
	Timeline.Wait(CHANGE_TIME)
	IsNear:Set(true)
	Timeline.Wait(CHANGE_TIME)
	IsLocked:Set(false)
	Timeline.Wait(CHANGE_TIME * 1.5)
	HasKey:Set(false)
	Timeline.Wait(CHANGE_TIME)
	IsNear:Set(false)
	Timeline.Wait(CHANGE_TIME)
	IsLocked:Set(true)
	Timeline.Wait(CHANGE_TIME)
end

return YesOrNo
