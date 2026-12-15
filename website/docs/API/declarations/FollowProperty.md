---
sidebar_position: 5
---

# FollowProperty
One-way sync from an instance property into a Seam value state.

|Type|Since|Scoped|
|----|-----|------|
|Declaration|0.0.3|No|

## Constructor
```luau
[Seam.FollowProperty(PropertyName : string)] = Value
```

## Usage
When the named property changes on the instance, the provided `Value` is updated. Changes to the state do **not** write back to the property.

```luau
local CurrentColor = Seam.Value(Color3.fromRGB(255, 255, 255))

Seam.New(MyPart, {
	[Seam.FollowProperty "Color"] = CurrentColor,
})

MyPart.Color = Color3.fromRGB(50, 50, 50) -- CurrentColor updates
```

It doesn't sync when attached. Only later property changes update the state. Call `Destroy()` on the declaration to stop following on every instance it was used on.
