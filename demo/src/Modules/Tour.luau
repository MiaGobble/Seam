local Tour = {}

-- Types
export type Scene = {
	Title : string,
	Features : {string},
	Code : string,
	IsInWorld : boolean?, -- Hides the dark background so the 3D world shows behind the stage
	IsBare : boolean?, -- Hides the caption, for scenes that are their own title card
	Play : (scope : any, stage : Frame, scenes : {Scene}) -> (),
}

-- Constants
const FADE_INFO = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
const FADE_TIME = 0.4
const SCENE_HOLD = 1.5
const STAGE_WIDTH = 0.6
const INPUT_PRIORITY = 2000
const START_DELAY = 5 -- Lets the place finish loading so hiccups do not land in the recording

-- Services
const PlayersService = game:GetService("Players")
const ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Imports
local Data = ReplicatedStorage.Data
local SharedModules = ReplicatedStorage.SharedModules
local Packages = SharedModules.Packages
local Modules = script.Parent
local Components = Modules.Components
local Palette = require(Data.Palette)
local Seam = require(Packages.Seam)
local Timeline = require(Modules.Timeline)
local Caption = require(Components.Caption)
local CodePanel = require(Components.CodePanel)

-- Variables
local RootScope = Seam.Scope(Seam)
local Scenes : {Scene} = {}
local SceneScope = nil
local SceneTransparency = nil
local DirectorThread = nil
local SceneIndex = 0
local CaptionCount = 0 -- Scenes that show a caption, so a bare outro is not counted
local IsPaused = RootScope:Value(false)
local BackgroundFade = RootScope:Value(0)
local Gui = nil

local function CloseScene()
	if SceneScope == nil then
		return
	end

	SceneTransparency:Set(1)
	BackgroundFade:Set(0)
	Timeline.WaitExact(FADE_TIME)

	SceneScope:Destroy()
	SceneScope = nil
end

local function OpenScene(index : number)
	local Scene = Scenes[index]

	SceneIndex = index
	SceneScope = RootScope:InnerScope()
	SceneTransparency = SceneScope:Value(1)

	local Holder = SceneScope:New("CanvasGroup", {
		Name = Scene.Title,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = SceneScope:Tween(SceneTransparency, FADE_INFO),
		Parent = Gui,
	})

	local Stage = SceneScope:New("Frame", {
		Name = "Stage",
		Size = UDim2.fromScale(STAGE_WIDTH, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = Holder,
	})

	CodePanel(SceneScope, {
		Code = Scene.Code,
		Parent = Holder,
	})

	if not Scene.IsBare then
		Caption(SceneScope, {
			Index = index,
			Count = CaptionCount,
			Title = Scene.Title,
			Features = Scene.Features,
			Parent = Stage,
		})
	end

	SceneTransparency:Set(0)
	BackgroundFade:Set(if Scene.IsInWorld then 1 else 0)

	return Stage
end

-- Plays every scene from startIndex to the end, fading between them
local function DirectFrom(startIndex : number)
	for index = startIndex, #Scenes do
		CloseScene()

		local Stage = OpenScene(index)

		Scenes[index].Play(SceneScope, Stage, Scenes)
		Timeline.Wait(SCENE_HOLD)
	end
end

local function JumpToScene(index : number)
	if DirectorThread ~= nil then
		task.cancel(DirectorThread)
	end

	-- Set right away, so quick presses add up before the next scene opens
	SceneIndex = math.clamp(index, 1, #Scenes)
	DirectorThread = task.spawn(DirectFrom, SceneIndex)
end

local function CreateKeyAction(name : string, keyCode : Enum.KeyCode, callback : () -> ())
	return RootScope:New("InputAction", {
		Name = name,
		Type = Enum.InputActionType.Bool,

		[Seam.OnEvent("Pressed")] = callback,

		[Seam.Children] = {
			RootScope:New("InputBinding", {
				KeyCode = keyCode,
			}),
		},
	})
end

local function TogglePause()
	IsPaused:Set(Timeline.TogglePause())
end

local function SkipForward()
	JumpToScene(SceneIndex + 1)
end

local function SkipBackward()
	JumpToScene(SceneIndex - 1)
end

local function CreateControls()
	RootScope:New("InputContext", {
		Name = "TourControls",
		Priority = INPUT_PRIORITY,
		Sink = true,
		Parent = ReplicatedStorage,

		[Seam.Children] = {
			CreateKeyAction("Pause", Enum.KeyCode.Space, TogglePause),
			CreateKeyAction("Next", Enum.KeyCode.Period, SkipForward),
			CreateKeyAction("Previous", Enum.KeyCode.Comma, SkipBackward),
		},
	})
end

function Tour.Play(scenes : {Scene})
	local PlayerGui = PlayersService.LocalPlayer:WaitForChild("PlayerGui")

	Scenes = scenes

	for _, scene in scenes do
		if not scene.IsBare then
			CaptionCount += 1
		end
	end

	Gui = RootScope:New("ScreenGui", {
		Name = "Tour",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		Parent = PlayerGui,

		[Seam.Children] = {
			RootScope:New("Frame", {
				Name = "Background",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Palette.Background,
				BackgroundTransparency = RootScope:Tween(BackgroundFade, FADE_INFO),
				BorderSizePixel = 0,
				ZIndex = 0,
			}),

			RootScope:New("TextLabel", {
				Name = "Paused",
				Position = UDim2.fromOffset(64, 48),
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundTransparency = 1,
				FontFace = Palette.BodyFont,
				Text = "PAUSED",
				TextSize = 14,
				TextColor3 = Palette.Muted,
				Visible = IsPaused,
				ZIndex = 2,
			}),
		},
	})

	CreateControls()
	task.wait(START_DELAY)
	JumpToScene(1)
end

return Tour
