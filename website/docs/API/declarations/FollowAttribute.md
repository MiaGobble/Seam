---
sidebar_position: 6
---

# FollowAttribute
One-way sync from an instance attribute into a Seam value state.

|Type|Since|Scoped|
|----|-----|------|
|Declaration|0.0.3|No|

## Constructor
```luau
[Seam.FollowAttribute(AttributeName : string)] = Value
```

## Usage
When the named attribute changes, the provided `Value` is updated. Changes to the state do **not** write back to the attribute.

```luau
local NumApples = Seam.Value(0)

Seam.New(MyObject, {
	[Seam.FollowAttribute "Apples"] = NumApples,
})

MyObject:SetAttribute("Apples", 5) -- NumApples becomes 5
```

It doesn't sync when attached. Only later attribute changes update the state. Call `Destroy()` on the declaration to stop following on every instance it was used on.
