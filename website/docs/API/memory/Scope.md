---
sidebar_position: 1
---

# Scope
A memory manager that owns Seam objects and cleans them up together.

|Type|Since|Scoped|
|----|-----|------|
|Memory|0.0.1|Yes|

## Constructor
```luau
Seam.Scope(ScopedObjects : {[string] : SeamScopableObject}) -> Scope
```

Pass a table of Seam constructors (or the whole `Seam` module) to make those APIs available on the scope as methods. Calling something through the scope that can't be scoped, like `Strip` or `Configure`, errors.

## Methods
#### `New(Class, Properties) -> Instance`
Scoped version of `Seam.New`.

#### `Value(InitialValue) -> Value`
#### `Computed(Callback) -> Computed`
#### `Effect(Callback) -> Effect`
#### `ForPairs(TrackedValue, Callback, IsEqual?) -> ForPairs`
#### `Resource(Callback) -> Resource`
#### `Bezier(Alpha, Origin, Midpoint, Target) -> Bezier`
#### `Lerp(State, Min, Max) -> Lerp`
#### `Match(Source, Conditions) -> Match`
#### `Not(Source) -> Computed`
#### `And(...) -> Computed`
#### `Or(...) -> Computed`
#### `Hold(Target, Interval) -> Hold`
#### `Delay(Source, DelayTime) -> Delay`
#### `Randomizer(Min, Max, UpdateInterval) -> Randomizer`
#### `Derivative(Mover) -> Derivative`
#### `Sequenced(Sequence, Properties?) -> Sequenced`
#### `MapValues(Userdata) -> {[any] : Value}`
#### `Spring(Target, Speed, Dampening) -> Spring`
#### `Tween(Target, TweenInfo) -> Tween`
#### `Rendered(Callback) -> Rendered`
#### `EventSequence(Keyframes) -> EventSequence` (deprecated)
#### `OnChanged(Object, Callback) -> RBXScriptConnection | Connection`
#### `OnAttributeChanged(AttributeName)`
#### `OnEvent(EventName)`
#### `Inspect(State, DebugName) -> Connection`

Each of the above mirrors the global API. Return values are registered on the scope and destroyed with it.

#### `InnerScope(ScopedObjects?) -> Scope`
Creates a child scope. If `ScopedObjects` is omitted, the child inherits the parent's scoped constructors. Extra keys in `ScopedObjects` override parent keys. The child is owned by the parent bucket.

#### `AddObject(Object) -> Object`
Manually registers an object (instance, connection, Seam object, etc.) for cleanup.

#### `RemoveObject(Object)`
Removes an object from the scope bucket without destroying the scope.

#### `CleanInnerScopes()`
Destroys every nested scope created with `InnerScope` and removes them from the bucket.

#### `Destroy()`
Destroys the scope and cleans up everything in its bucket. Destroying an inner scope also removes it from its parent. Calling methods on a destroyed scope warns and no-ops, unless [`AllowScopeReuse`](/docs/API/utilities/Configure#allowscopereuse-boolean) is on.

## Usage
Create a scope with the constructors you need:

```luau
local MyScope = Seam.Scope({
	New = Seam.New,
	Value = Seam.Value,
	Computed = Seam.Computed,
	Spring = Seam.Spring,
})
```

Or inherit everything from Seam:

```luau
local MyScope = Seam.Scope(Seam)
```

Anything created through the scope is cleaned up when the scope is destroyed:

```luau
local Gui = MyScope:New("ScreenGui", {
	Parent = PlayerGui,
})

local Position = MyScope:Value(0)
local Springed = MyScope:Spring(Position, 20, 1)

MyScope:New("Frame", {
	Parent = Gui,
	Position = MyScope:Computed(function(Use)
		return UDim2.fromScale(Use(Springed), 0)
	end),
})

-- Later:
MyScope:Destroy() -- Gui, Position, Springed, and connections are cleaned up
```

Use `InnerScope` for temporary subgroups:

```luau
local FramesScope = MyScope:InnerScope()

FramesScope:New("Frame", {
	Parent = Gui,
})

FramesScope:Destroy() -- Only cleans the inner group
-- Or:
MyScope:CleanInnerScopes() -- Destroys all inner scopes
```

Plain functions placed in the scope table receive the scope as their first argument. Manual ownership is available when something was not created through a scoped method:

```luau
MyScope:AddObject(SomeConnection)
MyScope:RemoveObject(SomeConnection)
```
