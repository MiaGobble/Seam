---
sidebar_position: 11
---

# Effect
Runs a callback right away, then again whenever a state it reads changes. Use it for side effects, like printing, playing a sound, or saving, where a `Computed` would have no value to return.

|Type|Since|Scoped|
|----|-----|------|
|State|2.0.0|Yes|

## Constructor
```luau
Seam.Effect(Callback : (Use : (State | any) -> any) -> ()) -> Effect
```

## Methods
#### `Destroy()`
Stops the effect. It won't run again, even if its states change.

## Usage
```luau
local Health = Seam.Value(100)

Seam.Effect(function(Use)
	print(`Health is now {Use(Health)}`)
end) -- Prints "Health is now 100"

Health:Set(80) -- Prints "Health is now 80"
```

`Use` works the same as in `Computed`. Reading a state through `Use` subscribes to it, and dependencies are tracked per run, so a branch that stops reading a state stops listening to it:

```luau
local IsShowingGold = Seam.Value(true)
local Gold = Seam.Value(10)
local Gems = Seam.Value(2)

Seam.Effect(function(Use)
	if Use(IsShowingGold) then
		print(`Gold: {Use(Gold)}`)
		return
	end

	print(`Gems: {Use(Gems)}`)
end)

IsShowingGold:Set(false) -- Prints "Gems: 2"
Gold:Set(50) -- Prints nothing, since the effect no longer reads Gold
```

An effect isn't a state, so it has no `Get()` and can't be bound to a property. If you need a value out of it, use `Computed` instead.

Create it through a scope and it is destroyed with the scope:

```luau
local MyScope = Seam.Scope(Seam)

MyScope:Effect(function(Use)
	print(Use(Health))
end)

MyScope:Destroy() -- The effect stops
```
