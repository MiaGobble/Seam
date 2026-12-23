---
sidebar_position: 10
---

# Not
A state that's `true` when another state is `false` or `nil`.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Not(Source : State | any) -> Computed
```

The result is always `true` or `false`. As in Luau, only `false` and `nil` count as false, so `0` and `""` count as true.

## Methods
#### `Get() -> boolean`
The opposite of `Source`, as a boolean. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops updating and cleans up.

## Usage
```luau
local IsLoading = Seam.Value(true)

Seam.New(PlayButton, {
	Active = Seam.Not(IsLoading),
})

IsLoading:Set(false) -- PlayButton.Active is now true
```
