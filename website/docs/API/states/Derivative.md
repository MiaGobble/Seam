---
sidebar_position: 16
---

# Derivative
A state that tells you how fast something is changing.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Derivative(Mover : State | BasePart | Attachment | GuiObject) -> Derivative
```

`Mover` can be a state holding any type, or an instance. For an instance, the result is the velocity of its position.

## Methods
#### `Get() -> any`
How much `Mover` changes per second. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops measuring and cleans up.

## Usage
Tilt a frame based on how fast it's moving:

```luau
local X = Seam.Spring(TargetX, 15, 0.6)
local Speed = Seam.Derivative(X)

Seam.New(Card, {
	Position = Seam.Computed(function(Use)
		return UDim2.fromOffset(Use(X), 100)
	end),

	Rotation = Seam.Computed(function(Use)
		return math.clamp(Use(Speed) / 50, -15, 15)
	end),
})
```

Follow a part, no matter what moves it:

```luau
local Velocity = Seam.Derivative(workspace.Ball)

Seam.New(SpeedLabel, {
	Text = Seam.Computed(function(Use)
		return `{math.round(Use(Velocity).Magnitude)} studs/s`
	end),
})
```

A `Derivative` is a state, so the derivative of a velocity is an acceleration.

### What you get for each type
|`Mover`|Result|
|-|-|
|Number, `Vector2`, `Vector3`, `UDim`, `UDim2`|The same type, per second. `UDim` offsets are whole pixels, so any decimals are cut off|
|`Color3`|A `Color3` with the change in `R`, `G`, and `B`, which can be negative|
|`CFrame`|A `CFrame`. Its position is the velocity, and its rotation is how far it turns in a second, which wraps around past half a turn|
|Other types `Spring` and `Tween` can animate, like `NumberRange`|A list of numbers, one for each part of the value, since these types can't hold every rate|
|Types that can't be animated, like strings and booleans|`nil`|
|`BasePart`|A `Vector3`, in studs per second|
|`Attachment`|A `Vector3`, in studs per second, in world space|
|`GuiObject`|A `Vector2`, in pixels per second|

### When it updates
A state is measured once a frame while it's changing, one frame behind it. When it stops, the result goes back to zero. If the state jumps, like when you call `Set` on a `Value`, you get one frame with a very high number. Put a spring between them to smooth it out.

:::warning

An instance is read every frame until the `Derivative` or the instance is destroyed. Make it with a scope, or call `Destroy` when you're done with it.

:::
