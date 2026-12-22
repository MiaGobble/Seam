---
sidebar_position: 10
---

# Immediate
Makes a state's changes go out right away when updates are deferred.

|Type|Since|Scoped|
|----|-----|------|
|Utility|2.1.0|No|

:::info

This is an early access feature. It does nothing unless [`DeferUpdates`](/docs/API/utilities/Configure#deferupdates-boolean) is turned on.

:::

## Constructor
```luau
Seam.Immediate(State : State) -> State
```

Returns the same state, so you can wrap a state where you create it. It errors if you pass anything else.

## Usage
```luau
Seam.Configure({DeferUpdates = true})

local Health = Seam.Immediate(Seam.Value(100))

Seam.OnChanged(Health, function(_, NewHealth)
	print(NewHealth)
end)

Health:Set(50) -- Prints 50 before the next line runs
print("done")
```

In a scope, create the state through the scope and wrap it: `Seam.Immediate(Scope:Value(100))`.

An immediate computed updates as soon as anything it depends on changes, so the states it reads become immediate too. This can't be undone.

An immediate change also sends every other update that was waiting, so use it only where the timing matters. An open [`Batch`](/docs/API/utilities/Batch) still holds immediate states back until it ends.
