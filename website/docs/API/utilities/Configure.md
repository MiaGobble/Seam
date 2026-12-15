---
sidebar_position: 9
---

# Configure
Sets options for how Seam works internally.

|Type|Since|Scoped|
|----|-----|------|
|Utility|2.0.0|No|

## Constructor
```lua
Seam.Configure(Configuration : {[string] : any})
```

## Usage
```lua
Seam.Configure({
	MaxAnimationFPS = 30,
})
```

Each call only changes the keys you pass. Options from earlier calls that you leave out keep their value. Settings apply to all of Seam.

A setting with the wrong type errors, and nothing from that call is applied.

## Options
#### `MaxAnimationFPS : number`
How many times a second springs and tweens update. Defaults to `math.huge`, which means every frame.

Lower it for a choppier, stop-motion look, or to save work when lots of things animate at once. Animations keep their speed and still finish on time, they just move in fewer steps. For example, at `10` a one-second tween updates 10 times instead of 60.

Must be above `0`. It can be changed at any time, and running animations pick it up on their next frame. `Rendered` states are not limited by it. Use `MaxRenderedFPS` for those.

#### `MaxRenderedFPS : number`
How many times a second `Rendered` callbacks run. Defaults to `math.huge`, which means every frame.

The callback's delta time still covers all the time since its last run, so code that scales by delta time keeps its speed. Must be above `0`, and can be changed at any time.
