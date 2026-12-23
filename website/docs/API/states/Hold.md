---
sidebar_position: 13
---

# Hold
A state that follows another state, but only updates every so often.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Hold(
	Target : State | any,
	Interval : State | number
) -> Hold
```

`Interval` is the shortest time between updates, in seconds.

## Methods
#### `Get() -> any`
The value from the last update. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops following `Target` and cleans up.

## Usage
Hold a spring to give it a choppy, stop-motion look:

```luau
local Position = Seam.Spring(TargetPosition, 10, 0.5)

Seam.New(MyFrame, {
	Position = Seam.Hold(Position, 0.1), -- Moves 10 times a second
})
```

It's also useful for a value that changes a lot, when what reads it is slow or hard to read at full speed, like a speedometer label.

When `Interval` has passed, `Hold` takes the latest value of `Target` and skips the ones in between. The last value always arrives, even if `Target` stops changing partway through an interval. If `Target` hasn't changed in a while, its next change shows up on the next frame.

To slow down every animation at once instead, set [`MaxAnimationFPS`](/docs/API/utilities/Configure#maxanimationfps-number).
