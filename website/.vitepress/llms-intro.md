# Seam

> Seam is a reactive state and animation library for Roblox, written in Luau. You declare what UI and gameplay should look like as a function of state, and Seam keeps instances in sync. Springs, tweens, and bezier curves are states on the same dependency graph as everything else.

Install Seam with Pesde (`pesde add miagobble/seam`), Wally (`miagobble/seam`), or the .rbxm from https://github.com/MiaGobble/Seam/releases. Require it like any other module: `local Seam = require(path.to.Seam)`.

## Writing Seam code

These docs describe Seam 2. Code written for Seam 1.x and older, including most posts on the Seam blog, uses an API that no longer exists. Follow these rules when writing Seam code:

- Read a state with `State:Get()` and write it with `State:Set(NewValue)`. States have no `.Value` property and no `.Changed` signal. Other fields use named getters and setters, like `Spring:SetTarget(Goal)` and `Spring:GetVelocity()`.
- React to changes with `Seam.Effect(function(Use) ... end)` or `Seam.OnChanged(State, Callback)`.
- Inside `Seam.Computed` and `Seam.Effect`, read dependencies through `Use(State)`. Calling `State:Get()` inside the callback reads the value without subscribing to it.
- Apply a state to an instance by passing it as a property to `Seam.New`. Passing an existing instance instead of a class name hydrates it.
- Call constructors and declarations on the module directly: `Seam.New`, `Seam.Value`, `[Seam.Children]`, `[Seam.OnEvent "Activated"]`. Don't alias them to locals.
- Animate by wrapping a state: `Seam.Spring(Target, Speed, Dampening)` or `Seam.Tween(Target, TweenInfo)`. When `Target` is a state, changing it retargets the animation.
- Manage memory with scopes. `local Scope = Seam.Scope(Seam)` exposes every constructor as a method (`Scope:New`, `Scope:Value`, `Scope:Spring`), and `Scope:Destroy()` cleans up everything made through it.
- Components are plain functions that take a scope and a properties table, and return an instance. There is no `Seam.Component`.

The 2.0 release post lists what changed from 1.x: https://seam.igottic.com/blog/2.0-update
