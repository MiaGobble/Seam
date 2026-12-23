-- Services
const ReplicatedFirst = game:GetService("ReplicatedFirst")
const StarterGui = game:GetService("StarterGui")

-- Imports
local Modules = ReplicatedFirst.Modules
local Scenes = Modules.AnimationUpdate
local Tour = require(Modules.Tour)
local UpdateTitle = require(Scenes.UpdateTitle)
local OneSpringCard = require(Scenes.OneSpringCard)
local Echoes = require(Scenes.Echoes)
local OnATimeline = require(Scenes.OnATimeline)
local Variety = require(Scenes.Variety)
local ChoppyAndRandom = require(Scenes.ChoppyAndRandom)
local SpeedAsAState = require(Scenes.SpeedAsAState)
local PagesThatStay = require(Scenes.PagesThatStay)
local YesOrNo = require(Scenes.YesOrNo)
local ValueForEachEntry = require(Scenes.ValueForEachEntry)
local Parade = require(Scenes.Parade)
local UpdateOutro = require(Scenes.UpdateOutro)

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)

Tour.Play({
	UpdateTitle,
	OneSpringCard,
	Echoes,
	OnATimeline,
	Variety,
	ChoppyAndRandom,
	SpeedAsAState,
	PagesThatStay,
	YesOrNo,
	ValueForEachEntry,
	Parade,
	UpdateOutro,
})
