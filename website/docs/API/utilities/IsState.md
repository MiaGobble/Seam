---
sidebar_position: 3
---

# IsState
Returns whether a value is a recognized Seam state.

|Type|Since|Scoped|
|----|-----|------|
|Utility|0.3.3|No|

## Constructor
```luau
Seam.IsState(CheckedValue : any?) -> boolean
```

## Usage
Returns `true` for every Seam state: `Value`, `Computed`, `ForPairs`, `Spring`, `Tween`, `Bezier`, `Lerp`, `Match`, `Not`, `And`, `Or`, `Hold`, `Delay`, `Randomizer`, `Derivative`, `Sequenced`, `Resource`, and `Rendered`. Effects and event sequences aren't states, so they return `false`.

```luau
print(Seam.IsState(Seam.Value(100))) -- true
print(Seam.IsState(200)) -- false
```
