---
sidebar_position: 1
---

# SetValue
Calls `:Set()` when the input has one, and returns the new value.

|Type|Since|Scoped|
|----|-----|------|
|Utility|0.3.1|No|

## Constructor
```luau
Seam.SetValue(State : any?, NewValue : any?) -> any?
```

## Usage
```luau
local MyValue = Seam.Value(1000)

local Result = Seam.SetValue(MyValue, 1001)
-- Result == 1001, MyValue:Get() == 1001
```

If `State` is `nil`, returns `NewValue` unchanged. If `State` is a table with a `Set` method, that method is called. Anything else is left alone and `NewValue` is still returned.
