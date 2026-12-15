-- Services
const ReplicatedFirst = game:GetService("ReplicatedFirst")
const StarterGui = game:GetService("StarterGui")

-- Imports
local Modules = ReplicatedFirst.Modules
local Scenes = Modules.Scenes
local Tour = require(Modules.Tour)
local Title = require(Scenes.Title)
local SpringsAndTweens = require(Scenes.SpringsAndTweens)
local ExpressiveButton = require(Scenes.ExpressiveButton)
local BezierPath = require(Scenes.BezierPath)
local DerivedState = require(Scenes.DerivedState)
local InventoryList = require(Scenes.InventoryList)
local LoadingStates = require(Scenes.LoadingStates)
local Themes = require(Scenes.Themes)
local ComponentsAndScopes = require(Scenes.ComponentsAndScopes)
local MovingPlatforms = require(Scenes.MovingPlatforms)
local WorldMeetsUI = require(Scenes.WorldMeetsUI)
local Outro = require(Scenes.Outro)

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)

Tour.Play({
	Title,
	SpringsAndTweens,
	ExpressiveButton,
	BezierPath,
	DerivedState,
	InventoryList,
	LoadingStates,
	Themes,
	ComponentsAndScopes,
	MovingPlatforms,
	WorldMeetsUI,
	Outro,
})
