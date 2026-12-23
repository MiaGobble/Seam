---
sidebar_position: 15
---

# Randomizer
A state that picks a new random number every so often.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Randomizer(
	Min : State | number,
	Max : State | number,
	UpdateInterval : State | number
) -> Randomizer
```

Picks a number between `Min` and `Max` every `UpdateInterval` seconds. The number usually has decimals. For whole numbers, round it in a `Computed`.

## Methods
#### `Get() -> number`
The current number. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops picking numbers and cleans up.

## Usage
A flickering light:

```luau
Seam.New(PointLight, {
	Brightness = Seam.Randomizer(0.5, 2, 0.1),
})
```

Wrap it in a spring to drift smoothly from one number to the next:

```luau
Seam.New(MyFrame, {
	Rotation = Seam.Spring(Seam.Randomizer(-5, 5, 0.5), 5, 1),
})
```

If `Min` or `Max` is a state, changing it takes effect the next time a number is picked.

:::warning

A `Randomizer` keeps running until it's destroyed. Make it with a scope, or call `Destroy` when you're done with it.

:::
