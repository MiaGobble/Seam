local ExpressiveButton = {}

-- Constants
const BUTTON_SIZES = {
	Idle = UDim2.fromOffset(280, 84),
	Hover = UDim2.fromOffset(304, 92),
	Press = UDim2.fromOffset(262, 76),
}
const BUTTON_COLORS = {
	Idle = Color3.fromHex("#242424"),
	Hover = Color3.fromHex("#e6e6e6"),
	Press = Color3.fromHex("#ffffff"),
}
const TEXT_COLORS = {
	Idle = Color3.fromHex("#e6e6e6"),
	Hover = Color3.fromHex("#121212"),
	Press = Color3.fromHex("#121212"),
}
const POP_SIZE = UDim2.fromOffset(48, 48)
const BUTTON_POSITION = UDim2.fromScale(0.5, 0.36)
const CURSOR_AWAY = UDim2.fromScale(0.82, 0.62)
const CURSOR_ON_BUTTON = UDim2.new(0.5, 100, 0.36, 24)
const CURSOR_SIZE = 18
const PRESS_COUNT = 3
const SEQUENCE_LENGTH = 7.2

-- Services
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Modules = script.Parent.Parent
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local Timeline = require(Modules.Timeline)

ExpressiveButton.Title = "Expressive buttons"
ExpressiveButton.Features = {"OnEvent", "Spring", "Computed", "EventSequence"}
ExpressiveButton.Code = [[
local State = Scope:Value("Idle")
local Presses = Scope:Value(0)

local Size = Scope:Spring(Scope:Computed(function(use)
	return SIZES[use(State)]
end), 20, 0.4)

Scope:New("TextButton", {
	Size = Size,
	BackgroundColor3 = Scope:Spring(Scope:Computed(function(use)
		return COLORS[use(State)]
	end), 18, 1),
	Text = Scope:Computed(function(use)
		return `Pressed {use(Presses)} times`
	end),

	[OnEvent "MouseEnter"] = function()
		State:Set("Hover")
	end,

	[OnEvent "MouseButton1Up"] = function()
		State:Set("Hover")
		Presses:Set(Presses:Get() + 1)
		Size:Set(Size:Get() + POP_SIZE) -- a little pop
	end,
})
]]

local function CreateStateSpring(scope : any, state : any, lookup : {[string] : any}, speed : number, dampening : number)
	return scope:Spring(scope:Computed(function(use)
		return lookup[use(state)]
	end), speed, dampening)
end

local function ReleaseButton(state : any, presses : any, size : any)
	state:Set("Hover")
	presses:Set(presses:Get() + 1)
	size:Set(size:Get() + POP_SIZE)
end

local function AddKeyframe(keyframes : {any}, delay : number, callback : () -> ())
	table.insert(keyframes, {delay, callback})
end

function ExpressiveButton.Play(scope : any, stage : Frame)
	local State = scope:Value("Idle")
	local Presses = scope:Value(0)
	local CursorTarget = scope:Value(CURSOR_AWAY)
	local Size = CreateStateSpring(scope, State, BUTTON_SIZES, 20, 0.4)
	local Keyframes = {}

	scope:New("TextButton", {
		Name = "Button",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = BUTTON_POSITION,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		FontFace = Font.new(Palette.BodyFont.Family, Enum.FontWeight.Heavy),
		TextSize = 24,
		Parent = stage,

		Size = Size,
		Rotation = CreateStateSpring(scope, State, {Idle = 0, Hover = -2, Press = 3}, 12, 0.3),
		BackgroundColor3 = CreateStateSpring(scope, State, BUTTON_COLORS, 18, 1),
		TextColor3 = CreateStateSpring(scope, State, TEXT_COLORS, 18, 1),

		Text = scope:Computed(function(use)
			local Count = use(Presses)

			return if Count == 0 then "Press me" else `Pressed {Count} {if Count == 1 then "time" else "times"}`
		end),

		[Seam.OnEvent("MouseEnter")] = function()
			State:Set("Hover")
		end,

		[Seam.OnEvent("MouseLeave")] = function()
			State:Set("Idle")
		end,

		[Seam.OnEvent("MouseButton1Down")] = function()
			State:Set("Press")
		end,

		[Seam.OnEvent("MouseButton1Up")] = function()
			ReleaseButton(State, Presses, Size)
		end,
	})

	-- Stands in for the mouse, so the recording plays the same every time
	scope:New("Frame", {
		Name = "Cursor",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(CURSOR_SIZE, CURSOR_SIZE),
		Rotation = 45,
		BackgroundColor3 = Palette.Accent,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = stage,

		Position = scope:Spring(CursorTarget, 9, 0.8),

		[Seam.Children] = {
			scope:New("UIStroke", {
				Color = Palette.Background,
				Thickness = 2,
			}),
		},
	})

	AddKeyframe(Keyframes, 0.6, function()
		CursorTarget:Set(CURSOR_ON_BUTTON)
	end)

	AddKeyframe(Keyframes, 0.5, function()
		State:Set("Hover")
	end)

	for _ = 1, PRESS_COUNT do
		AddKeyframe(Keyframes, 0.7, function()
			State:Set("Press")
		end)

		AddKeyframe(Keyframes, 0.25, function()
			ReleaseButton(State, Presses, Size)
		end)
	end

	AddKeyframe(Keyframes, 0.9, function()
		CursorTarget:Set(CURSOR_AWAY)
		State:Set("Idle")
	end)

	scope:EventSequence(Keyframes):Play()
	Timeline.WaitExact(SEQUENCE_LENGTH) -- The sequence keeps its own clock
end

return ExpressiveButton
