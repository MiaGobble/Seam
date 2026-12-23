---
sidebar_position: 11
---

# And
A state that's `true` when all of its inputs are.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.And(... : State | any) -> Computed
```

Takes any number of states or values. The result is always `true` or `false`, unlike Luau's `and`, which gives you one of the inputs. As in Luau, only `false` and `nil` count as false, so `0` and `""` count as true.

With no inputs, it's `true`.

## Methods
#### `Get() -> boolean`
Whether every input counts as true. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops updating and cleans up.

## Usage
```luau
local IsOwned = Seam.Value(true)
local IsEquipped = Seam.Value(false)

Seam.New(EquipButton, {
	Visible = Seam.And(IsOwned, Seam.Not(IsEquipped)),
})
```

`And` stops at the first input that's false. The ones after it aren't read or followed until they can change the result.
