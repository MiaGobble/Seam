local ConstructorMetadata = {}

type ConstructorType = "index" | "object"

type Metadata = {
	CanBeScoped : boolean,
	Type : ConstructorType?,
}

local METADATA_BY_KEY : {[string] : Metadata} = {
	Children = { CanBeScoped = false, Type = "index" },
	Lifetime = { CanBeScoped = false, Type = "index" },
	Destroyed = { CanBeScoped = false, Type = "index" },
	Tags = { CanBeScoped = false, Type = "index" },
	OnAttached = { CanBeScoped = true, Type = "index" },
	OnChanged = { CanBeScoped = true, Type = "index" },
	StyleSheet = { CanBeScoped = false, Type = "index" },
	Value = { CanBeScoped = true, Type = "index" },
	Computed = { CanBeScoped = true, Type = "index" },
	Rendered = { CanBeScoped = true, Type = "index" },
	ForPairs = { CanBeScoped = true, Type = "index" },
	Resource = { CanBeScoped = true, Type = "object" },
	Bezier = { CanBeScoped = true, Type = "object" },
	Spring = { CanBeScoped = true, Type = "object" },
	Tween = { CanBeScoped = true, Type = "object" },
	EventSequence = { CanBeScoped = true, Type = "object" },
	OnEvent = { CanBeScoped = true, Type = nil },
	OnAttributeChanged = { CanBeScoped = true, Type = nil },
	Attribute = { CanBeScoped = false, Type = nil },
	FollowProperty = { CanBeScoped = false, Type = nil },
	FollowAttribute = { CanBeScoped = false, Type = nil },
	Component = { CanBeScoped = true, Type = nil },
	GetValue = { CanBeScoped = false, Type = nil },
	SetValue = { CanBeScoped = false, Type = nil },
	IsState = { CanBeScoped = false, Type = nil },
	IsComponent = { CanBeScoped = false, Type = nil },
	LockValue = { CanBeScoped = false, Type = nil },
	Inspect = { CanBeScoped = true, Type = nil },
}

local TARGET_TO_METADATA : {[{[any] : any} | ((...any) -> ...any)] : Metadata} = setmetatable({}, {
	__mode = "k",
}) :: any

local IsRegistered = false

local function RegisterAll(constructors : {[string] : any})
	for key, metadata in METADATA_BY_KEY do
		local target = constructors[key]
		if target ~= nil then
			TARGET_TO_METADATA[target] = metadata
		end
	end
end

local function EnsureRegistered()
	if IsRegistered then
		return
	end

	local Constructors = script.Parent.Parent.Constructors
	local Connections = Constructors.Connections
	local Declarations = Constructors.Declarations
	local States = Constructors.States
	local Utilities = Constructors.Utilities

	RegisterAll({
		Children = require(Declarations.Children),
		Lifetime = require(Declarations.Lifetime),
		Destroyed = require(Declarations.Destroyed),
		Tags = require(Declarations.Tags),
		OnAttached = require(Connections.OnAttached),
		OnChanged = require(Connections.OnChanged),
		Value = require(States.Value),
		Computed = require(States.Computed),
		Rendered = require(States.Rendered),
		ForPairs = require(States.ForPairs),
		Resource = require(States.Resource),
		Bezier = require(States.Bezier),
		Spring = require(States.Animation.Spring),
		Tween = require(States.Animation.Tween),
		EventSequence = require(Declarations.EventSequence),
		OnEvent = require(Connections.OnEvent),
		OnAttributeChanged = require(Connections.OnAttributeChanged),
		Attribute = require(Declarations.Attribute),
		FollowProperty = require(Declarations.FollowProperty),
		FollowAttribute = require(Declarations.FollowAttribute),
		Component = require(Declarations.Component),
		GetValue = require(Utilities.GetValue),
		SetValue = require(Utilities.SetValue),
		IsState = require(Utilities.IsState),
		IsComponent = require(Utilities.IsComponent),
		LockValue = require(Utilities.LockValue),
		Inspect = require(Utilities.Inspect),
	})

	IsRegistered = true
end

local function GetLegacyType(target : any) : ConstructorType?
	if typeof(target) ~= "table" then
		return nil
	end

	if target.__SEAM_INDEX then
		return "index"
	end

	if target.__SEAM_OBJECT then
		return "object"
	end

	return nil
end

function ConstructorMetadata.GetCanBeScoped(target : any) : boolean?
	EnsureRegistered()

	local metadata = TARGET_TO_METADATA[target]
	if metadata then
		return metadata.CanBeScoped
	end

	if typeof(target) == "table" and target.__SEAM_CAN_BE_SCOPED ~= nil then
		return target.__SEAM_CAN_BE_SCOPED
	end

	return nil
end

function ConstructorMetadata.GetType(target : any) : ConstructorType?
	EnsureRegistered()

	local metadata = TARGET_TO_METADATA[target]
	if metadata then
		return metadata.Type
	end

	return GetLegacyType(target)
end

return ConstructorMetadata
