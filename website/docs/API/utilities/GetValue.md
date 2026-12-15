---
sidebar_position: 2
---

# GetValue
Calls `:Get()` on a Seam state, or returns the input as-is.

|Type|Since|Scoped|
|----|-----|------|
|Utility|0.2.2|No|

## Constructor
```luau
Seam.GetValue(Input : any?) -> any?
```

## Usage
```luau
local MyValue = Seam.Value(5)

print(Seam.GetValue(MyValue)) -- 5
print(Seam.GetValue("Banana")) -- "Banana"
print(Seam.GetValue(nil)) -- nil
```

Safe when the input might be either a state or a plain value.
