---
sidebar_position: 7
---

# Bezier
A reactive state that evaluates a quadratic Bezier curve from four driving inputs.

|Type|Since|Scoped|
|----|-----|------|
|State|v1.0.0|Yes|

## Constructor
```lua
Seam.Bezier(
	Alpha : Value | any,
	Origin : Value | any,
	Midpoint : Value | any,
	Target : Value | any
) -> Bezier
```

`Alpha` must resolve to a number (clamped to `0`–`1`). `Origin`, `Midpoint`, and `Target` must resolve to the same type.

## Events
#### `Changed`
Fired when the computed curve value changes.

## Methods
#### `Get() -> any`
Current point on the curve.

#### `Set(NewValue : any)`
Sets origin, midpoint, and target to the same input. This does not write the computed point.

#### `GetAlpha() -> any`
#### `SetAlpha(NewAlpha : any)`
Interpolation progress. The getter returns the original input. The setter rebinds a constant or a state.

#### `GetOrigin() -> any`
#### `SetOrigin(NewOrigin : any)`
Curve start. Same read and rebind rules as alpha.

#### `GetMidpoint() -> any`
#### `SetMidpoint(NewMidpoint : any)`
Control point. Same read and rebind rules as alpha.

#### `GetTarget() -> any`
#### `SetTarget(NewTarget : any)`
Curve end. Same read and rebind rules as alpha.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time this state is bound to an instance property through `Seam.New` or `:Bind`. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Disconnects input listeners and cleans up.

## Usage
```lua
local Progress = Seam.Value(0)
local Start = Vector2.new(0, 0)
local Control = Vector2.new(0.5, 1)
local Finish = Vector2.new(1, 0)

local Curve = Seam.Bezier(Progress, Start, Control, Finish)

Progress:Set(0.5)
print(Curve:Get())
```

Pass Seam states for any of the four inputs to keep the curve live. Multi-component types are evaluated per channel through Seam's value packer.
