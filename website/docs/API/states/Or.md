---
sidebar_position: 12
---

# Or
A state that's `true` when at least one of its inputs is.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Or(... : State | any) -> Computed
```

Takes any number of states or values. The result is always `true` or `false`, unlike Luau's `or`, which gives you one of the inputs. As in Luau, only `false` and `nil` count as false, so `0` and `""` count as true.

With no inputs, it's `false`.

## Methods
#### `Get() -> boolean`
Whether any input counts as true. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops updating and cleans up.

## Usage
```luau
local IsHovering = Seam.Value(false)
local IsSelected = Seam.Value(false)

Seam.New(Outline, {
	Enabled = Seam.Or(IsHovering, IsSelected),
})
```

`Or` stops at the first input that's true. The ones after it aren't read or followed until they can change the result.
