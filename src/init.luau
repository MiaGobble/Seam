-- Services
local RunService = game:GetService("RunService")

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

-- Variables
local Seam = {}

local function Init()
	if RunService:IsServer() then
		return -- Don't wait for game.Loaded on server
	end

	if not game:IsLoaded() then
		game.Loaded:Wait()

		-- There is this weird bug where, when loaded from ReplicatedFirst, the framework loads *too* fast and animations don't work on the frontend.
		-- This is a hacky workaround for this while I figure out a better solution.
	end
end

Seam.New = require(Declarations.New)
Seam.Batch = require(Modules.Batch)
Seam.Children = require(Declarations.Children)
Seam.Value = require(States.Value)
Seam.Computed = require(States.Computed)
Seam.Resource = require(States.Resource)
Seam.Bezier = require(States.Bezier)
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
Seam.Component = require(Declarations.Component)
Seam.Tags = require(Declarations.Tags)
Seam.StyleSheet = require(Declarations.StyleSheet)
Seam.SetValue = require(Utilities.SetValue)
Seam.IsState = require(Utilities.IsState)
Seam.IsComponent = require(Utilities.IsComponent)
Seam.LockValue = require(Utilities.LockValue)
Seam.Inspect = require(Utilities.Inspect)
Seam.OnAttached = require(Connections.OnAttached)
Seam.Destroyed = require(Declarations.Destroyed)
Seam.EventSequence = require(Declarations.EventSequence)
Seam.ForPairs = require(States.ForPairs)

Init()

return Seam
