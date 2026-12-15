---
sidebar_position: 5
---

# Rendered
A state that recomputes every frame on Seam's pre-update signal.

|Type|Since|Scoped|
|----|-----|------|
|State|0.0.3|Yes|

## Constructor
```luau
Seam.Rendered(Callback : (DeltaTime : number) -> any) -> Rendered
```

## Methods
#### `Get() -> any`
Latest callback result. Read-only. The first read forces one compute if the frame loop has not run yet.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time this state is bound to an instance property through `Seam.New` or `:Bind`. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Disconnects the frame listener and cleans up.

## Usage
Unlike `Computed`, `Rendered` is not dependency-driven. It runs every frame on Seam's pre-update loop (`PreRender` on the client, `Heartbeat` on the server). `DeltaTime` is measured with `os.clock()` between those callbacks.

```luau
local Angle = 0

Seam.New(MyPart, {
	CFrame = Seam.Rendered(function(DeltaTime)
		Angle += DeltaTime
		return CFrame.Angles(0, Angle, 0)
	end),
})
```

To run it less often than every frame, set [`MaxRenderedFPS`](/docs/API/utilities/Configure#maxrenderedfps-number) with `Seam.Configure`.

Use `Rendered` when you need continuous sampling of non-reactive data. Prefer `Computed` when updates should only happen because Seam states changed.
