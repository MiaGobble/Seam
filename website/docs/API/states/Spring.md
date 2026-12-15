---
sidebar_position: 3
---

# Spring
An animation state that approaches a target using spring physics.

|Type|Since|Scoped|
|----|-----|------|
|State|0.0.1|Yes|

## Constructor
```lua
Seam.Spring(
	Target : Value | any,
	Speed : Value | number,
	Dampening : Value | number
) -> Spring
```

If `Target` is a Seam state, its changes automatically retarget the spring. `Speed` and `Dampening` may also be states and are read each frame.

## Events
#### `Changed`
Fired when the position changes during simulation.

## Methods
#### `Get() -> any`
Current spring position.

#### `Set(NewValue : any)`
Snaps the start position to `NewValue` while keeping the current velocity.

#### `SetTarget(NewTarget : any)`
Retargets the spring. There is no getter for the target.

#### `GetVelocity() -> any`
#### `SetVelocity(NewVelocity : any)`
Current spring velocity.

#### `GetSpeed() -> number | Value`
#### `SetSpeed(NewSpeed : number | Value)`
Spring frequency. The getter returns whatever was passed in, including a state. A moving spring picks up a new speed immediately. A resting spring stores it until the next motion.

#### `GetDampening() -> number | Value`
#### `SetDampening(NewDampening : number | Value)`
Damping ratio. Same read and write rules as speed.
- `0`: undamped
- Between `0` and `1`: underdamped (bouncy)
- `1`: critically damped
- Greater than `1`: overdamped

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time this state is bound to an instance property through `Seam.New` or `:Bind`. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Stops simulation and cleans up.

## Usage
```lua
local Goal = Seam.Value(0)
local Motion = Seam.Spring(Goal, 30, 0.8)

Goal:Set(1) -- Retargets the spring

-- Or set the target directly:
Motion:SetTarget(0)
```

Bind to properties:

```lua
Seam.New("Frame", {
	Position = Seam.Spring(Goal, 25, 1),
})
```

Multi-component types such as `Vector3`, `UDim2`, and `Color3` are unpacked into per-channel springs. When settled within a small epsilon, the spring sleeps until the target or parameters change.
