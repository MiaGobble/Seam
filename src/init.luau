local Seam = {}

-- Services
const RunService = game:GetService("RunService")

-- Imports
local Constructors = script.Constructors
local Connections = Constructors.Connections
local Declarations = Constructors.Declarations
local Memory = Constructors.Memory
local States = Constructors.States
local Utilities = Constructors.Utilities
local Modules = script.Modules
local Types = require(Modules.Types)

-- Types extended
export type BaseState<T> = Types.BaseState<T>
export type Child = Types.Child
export type ForPairs<T> = Types.ForPairsInstance<T>
export type ForPairsInstance<T> = Types.ForPairsInstance<T>

local function Init()
	if RunService:IsServer() or game:IsLoaded() then
		return
	end

	-- Loaded from ReplicatedFirst, Seam can start too early and animations don't play on the client. Waiting for Loaded works around it.
	game.Loaded:Wait()
end

Seam.New = require(Declarations.New)
Seam.Batch = require(Modules.Batch)
Seam.Children = require(Declarations.Children)
Seam.Value = require(States.Value)
Seam.Computed = require(States.Computed)
Seam.Effect = require(States.Effect)
Seam.Resource = require(States.Resource)
Seam.Bezier = require(States.Bezier)
Seam.Lerp = require(States.Lerp)
Seam.Match = require(States.Match)
Seam.Not = require(States.Not)
Seam.And = require(States.And)
Seam.Or = require(States.Or)
Seam.Hold = require(States.Hold)
Seam.Delay = require(States.Delay)
Seam.Randomizer = require(States.Randomizer)
Seam.Derivative = require(States.Derivative)
Seam.Sequenced = require(States.Sequenced)
Seam.Spring = require(States.Animation.Spring)
Seam.Tween = require(States.Animation.Tween)
Seam.Scope = require(Memory.Scope)
Seam.OnEvent = require(Connections.OnEvent)
Seam.OnChanged = require(Connections.OnChanged)
Seam.Attribute = require(Declarations.Attribute)
Seam.OnAttributeChanged = require(Connections.OnAttributeChanged)
Seam.Lifetime = require(Declarations.Lifetime)
Seam.Rendered = require(States.Rendered)
Seam.FollowProperty = require(Declarations.FollowProperty)
Seam.FollowAttribute = require(Declarations.FollowAttribute)
Seam.GetValue = require(Utilities.GetValue)
Seam.Tags = require(Declarations.Tags)
Seam.StyleSheet = require(Declarations.StyleSheet)
Seam.SetValue = require(Utilities.SetValue)
Seam.IsState = require(Utilities.IsState)
Seam.Strip = require(Utilities.Strip)
Seam.MapValues = require(Utilities.MapValues)
Seam.Configure = require(Utilities.Configure)
Seam.Immediate = require(Utilities.Immediate)
Seam.Inspect = require(Utilities.Inspect)
Seam.Destroyed = require(Declarations.Destroyed)
Seam.EventSequence = require(Declarations.EventSequence)
Seam.ForPairs = require(States.ForPairs)

Init()

return Seam
