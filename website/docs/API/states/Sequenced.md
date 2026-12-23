---
sidebar_position: 17
---

# Sequenced
A state that changes its value on a timeline.

|Type|Since|Scoped|
|----|-----|------|
|State|2.1.0|Yes|

## Constructor
```luau
Seam.Sequenced(
	Sequence : {{TimeDelta : number, Callback : () -> any}},
	Properties : {
		Looped : (State | boolean)?,
		LoopDelayTime : (State | number)?,
		IsPlaying : (State | boolean)?,
	}?
) -> Sequenced
```

Each entry in `Sequence` is a time to wait after the previous one, in seconds, and a callback that returns the next value.

|Property|Default|What it does|
|-|-|-|
|`Looped`|`false`|Starts over after the last callback|
|`LoopDelayTime`|`0`|Extra time to wait before starting over, in seconds|
|`IsPlaying`|`true`|Pauses while it's `false`. Turning it back on resumes, or starts over if the sequence was finished|

## Methods
#### `Get() -> any`
What the latest callback returned. It's `nil` until the first one runs. Read-only.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops the sequence and cleans up.

## Usage
Use it like any other state. This frame jumps between two spots every second:

```luau
Seam.New(MyFrame, {
	Position = Seam.Sequenced({
		{0, function() return UDim2.fromScale(0.25, 0.5) end},
		{1, function() return UDim2.fromScale(0.75, 0.5) end},
	}, {
		Looped = true,
		LoopDelayTime = 1,
	}),
})
```

Give the first entry a time of `0` so the state has a value right away. Otherwise it's `nil` until the first callback runs, which doesn't work for properties, springs, or tweens.

When a sequence loops, it waits `LoopDelayTime` before going back to the first entry. Without it, a first entry of `0` would replace the last value right away.

### Animating between values
Wrap it in a spring or tween to move smoothly from one value to the next:

```luau
local Position = Seam.Sequenced({
	{0, function() return UDim2.fromScale(0.25, 0.5) end},
	{1, function() return UDim2.fromScale(0.75, 0.5) end},
}, {
	Looped = true,
	LoopDelayTime = 1,
})

Seam.New(MyFrame, {
	Position = Seam.Spring(Position, 15, 0.6),
})
```

### Controlling when it plays
It plays as soon as it's made. Pass a state to `IsPlaying` to control it:

```luau
local IsPlaying = Seam.Value(true)

Seam.New(CountdownLabel, {
	Text = Seam.Sequenced({
		{0, function() return "3" end},
		{1, function() return "2" end},
		{1, function() return "1" end},
		{1, function() return "Go!" end},
	}, {
		IsPlaying = IsPlaying,
	}),
})

IsPlaying:Set(false) -- Pauses the countdown
IsPlaying:Set(true) -- Carries on
```

If it starts paused, it's `nil` until it plays for the first time.

### What callbacks can do
A callback is normal code, so it can read other states or pick a random value before returning. If it yields, the sequence keeps going, and the value changes once it returns.

:::warning

A looped `Sequenced` keeps running until it's destroyed. Make it with a scope, or call `Destroy` when you're done with it.

:::

### Coming from EventSequence
`Sequenced` replaces [`EventSequence`](/docs/API/declarations/EventSequence). The timing works the same way, but callbacks return the next value, so you don't need a separate `Value` for them to set.

|`EventSequence`|`Sequenced`|
|-|-|
|`MyValue:Set(1)` in a callback|`return 1`, and use the `Sequenced` in place of `MyValue`|
|`Sequence:Play()`|Plays on its own, or set an `IsPlaying` state to `true`|
|`Sequence:Pause()` and `Sequence:Resume()`|Set the `IsPlaying` state to `false` and `true`|
|`Sequence:Stop()`|`Sequence:Destroy()`|
|`Sequence.Looped = true`|`Looped = true` in the properties|
|`Sequence.LoopDelayTime = 1`|`LoopDelayTime = 1` in the properties|
