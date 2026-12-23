---
sidebar_position: 14
---

# Delay
A state that repeats another state's changes a set time later.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Delay(
	Source : State | any,
	DelayTime : State | number
) -> Delay
```

`DelayTime` is in seconds. `Delay` starts with the value `Source` has when you make it.

## Methods
#### `Get() -> any`
The value `Source` had `DelayTime` seconds ago. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops following `Source` and cleans up. Changes that are still waiting are dropped.

## Usage
Every change is repeated in order, with the same timing, like an echo. Delay one spring by different amounts to make things trail behind each other:

```luau
local Position = Seam.Spring(MousePosition, 20, 0.8)

for Index = 1, 5 do
	Seam.New("Frame", {
		Parent = Gui,
		Position = Seam.Delay(Position, Index * 0.05),
	})
end
```

Changes are sent on the first frame after `DelayTime` has passed. If `Source` changes more than once in the same frame, those changes arrive together, so what reads the state only sees the last one.

If `DelayTime` is a state, changing it also affects the changes that are still waiting.
