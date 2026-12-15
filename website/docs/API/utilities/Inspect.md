---
sidebar_position: 8
---

# Inspect
Prints a Seam state's current value whenever it changes.

|Type|Since|Scoped|
|----|-----|------|
|Utility|0.3.3|Yes|

## Constructor
```lua
Inspect(State : State, DebugName : string) -> RBXScriptConnection
```

`DebugName` is required.

## Usage
```lua
local Test = Value("Started")

local Connection = Inspect(Test, "Test")

Test:Set("Ended")
-- Prints: SEAM_Test = Ended

Connection:Disconnect()
```
