---
sidebar_position: 8
---

# Lerp
A state that blends between two values, based on a number state.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Lerp(
	State : State | number,
	Min : State | any,
	Max : State | any
) -> Lerp
```

`State` decides how far along it is: `0` gives `Min`, `1` gives `Max`, and `0.5` is halfway. `Min` and `Max` must be the same type, and each can be a value or a state.

## Methods
#### `Get() -> any`
The blended value. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops updating and cleans up.

## Usage
One spring can drive as many properties as you want, and they all stay in sync:

```luau
local IsHovering = Seam.Value(false)

local Hover = Seam.Spring(Seam.Computed(function(Use)
	return if Use(IsHovering) then 1 else 0
end), 20, 0.6)

Seam.New("TextButton", {
	Size = Seam.Lerp(Hover, UDim2.fromOffset(200, 50), UDim2.fromOffset(220, 56)),
	BackgroundColor3 = Seam.Lerp(Hover, Color3.fromRGB(40, 40, 40), Color3.fromRGB(0, 170, 255)),
	Rotation = Seam.Lerp(Hover, 0, 3),

	[Seam.OnEvent "MouseEnter"] = function()
		IsHovering:Set(true)
	end,

	[Seam.OnEvent "MouseLeave"] = function()
		IsHovering:Set(false)
	end,
})
```

### Going past 0 and 1
`State` isn't clamped. A bouncy spring goes a little past its target, and the blended value goes past `Min` or `Max` with it. If you don't want that, clamp the number first:

```luau
local Clamped = Seam.Computed(function(Use)
	return math.clamp(Use(Hover), 0, 1)
end)
```

### Supported types
`Lerp` blends every type that `Spring` and `Tween` can animate, such as numbers, `Vector3`, `UDim2`, `Color3`, and `CFrame`. Types that can't be blended, like strings and booleans, switch from `Min` to `Max` halfway.
