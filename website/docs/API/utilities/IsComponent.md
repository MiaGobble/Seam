---
sidebar_position: 4
---

# IsComponent
Returns whether a value is a Seam component created with `Seam.Component`.

|Type|Since|Scoped|
|----|-----|------|
|Utility|0.3.3|No|

## Constructor
```lua
Seam.IsComponent(CheckedValue : any?) -> boolean
```

## Usage
```lua
local MyComponent = require(Path.To.Component) -- returned from Seam.Component(...)
local NotComponent = {Foo = "Hi!"}

print(Seam.IsComponent(MyComponent)) -- true
print(Seam.IsComponent(NotComponent)) -- false
```
