---
sidebar_position: 4
---

# Tween
An animation state that interpolates toward a target using `TweenInfo`.

|Type|Since|Scoped|
|----|-----|------|
|State|0.0.1|Yes|

## Constructor
```luau
Seam.Tween(
	Target : Value | any,
	TweenInfo : Value | TweenInfo
) -> Tween
```

If `Target` is a Seam state, its changes automatically retarget the tween. `TweenInfo` may also be a state and is read each frame.

## Methods
#### `Get() -> any`
Current interpolated value.

#### `Set(NewValue : any)`
Snaps both ends of the tween to `NewValue`.

#### `SetTarget(NewTarget : any)`
Starts a new tween toward `NewTarget` from the current position. There is no getter for the target.

#### `GetTweenInfo() -> TweenInfo | Value`
#### `SetTweenInfo(NewTweenInfo : TweenInfo | Value)`
The active tween information. The getter returns whatever was passed in, including a state.

#### `RandomizeTime(Change : number) -> Tween`
Multiplies the time by a random amount, up to `Change` either way. For example, `0.2` means up to 20% shorter or longer. Returns the same tween.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops simulation and cleans up.

## Usage
```luau
local Goal = Seam.Value(0)
local Motion = Seam.Tween(Goal, TweenInfo.new(0.5, Enum.EasingStyle.Quad))

Goal:Set(1) -- Retargets the tween

Motion:SetTarget(0)
Motion:SetTweenInfo(TweenInfo.new(1))
```

Use it in `Seam.New`:

```luau
Seam.New("Frame", {
	BackgroundTransparency = Seam.Tween(Goal, TweenInfo.new(0.3)),
})
```

### Making tweens less uniform
When lots of things tween at once, randomize their times so they don't all finish together:

```luau
for _, Star in Stars do
	Seam.New(Star, {
		ImageTransparency = Seam.Tween(Goal, TweenInfo.new(0.5)):RandomizeTime(0.4),
	})
end
```

As with springs, multi-component types are unpacked per channel. When the tween settles, it sleeps until retargeted.
