---
sidebar_position: 7
---

# Attribute
Sets an instance attribute, optionally kept in sync with a Seam state.

|Type|Since|Scoped|
|----|-----|------|
|Declaration|0.0.3|No|

## Constructor
```luau
[Seam.Attribute(AttributeName : string)] = any | State
```

## Usage
```luau
Seam.New(MyObject, {
	[Seam.Attribute "Lemons"] = 5,
})

print(MyObject:GetAttribute("Lemons")) -- 5
```

Pass a state to keep the attribute in sync:

```luau
local Count = Seam.Value(0)

Seam.New(MyObject, {
	[Seam.Attribute "Lemons"] = Count,
})

Count:Set(3) -- Attribute updates to 3
```

A state keeps the attribute in sync until the instance is destroyed. To stop sooner, keep the attribute declaration and call `Destroy()` on it. That stops it on every instance it was used on, and leaves the attribute at its last value:

```luau
local LemonsAttribute = Seam.Attribute "Lemons"

Seam.New(MyObject, {
	[LemonsAttribute] = Count,
})

LemonsAttribute:Destroy() -- MyObject stops following Count
```
