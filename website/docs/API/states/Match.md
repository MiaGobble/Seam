---
sidebar_position: 9
---

# Match
A state that picks a value from a table, using another state's value as the key.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Match(
	Source : State | any,
	Conditions : State | {[any] : State | any}
) -> Match
```

When `Source` changes, `Match` looks up its value in `Conditions`. If what it finds is a state, `Match` gives that state's value and follows it.

## Methods
#### `Get() -> any`
The value for the current key, or `nil` if there isn't one. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops updating and cleans up.

## Usage
```luau
local Status = Seam.Value("Idle")

local StatusColor = Seam.Match(Status, {
	Idle = Color3.fromRGB(120, 120, 120),
	Loading = Color3.fromRGB(255, 200, 0),
	Ready = Color3.fromRGB(0, 200, 100),
})

Seam.New(ExistingFrame, {
	BackgroundColor3 = Seam.Spring(StatusColor, 20, 1),
})

Status:Set("Ready") -- Springs to green
```

Keys can be any type, including booleans:

```luau
local Label = Seam.Match(IsOpen, {
	[true] = "Close",
	[false] = "Open",
})
```

### Switching pages
`Match` works in [`Seam.Children`](/docs/API/declarations/Children). Pages that aren't showing are unparented, not destroyed, so you can switch back to them:

```luau
local Page = Seam.Value("Home")

Seam.New(ExistingFrame, {
	[Seam.Children] = Seam.Match(Page, {
		Home = HomeFrame,
		Shop = ShopFrame,
	}),
})

Page:Set("Shop")
Page:Set("Home") -- HomeFrame is back
```
