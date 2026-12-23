---
sidebar_position: 9
---

# Configure
Sets options for how Seam works internally.

|Type|Since|Scoped|
|----|-----|------|
|Utility|2.0.0|No|

## Constructor
```luau
Seam.Configure(Configuration : {[string] : any})
```

## Usage
```luau
Seam.Configure({
	MaxAnimationFPS = 30,
})
```

Each call only changes the keys you pass. Options from earlier calls that you leave out keep their value. Settings apply to all of Seam.

A setting with the wrong type errors, and nothing from that call is applied.

## Options
#### `MaxAnimationFPS : number`
How many times a second springs, tweens, and the timed states (`Hold`, `Delay`, `Randomizer`, `Derivative`, and `Sequenced`) update. Defaults to `math.huge`, which means every frame.

Lower it for a choppier, stop-motion look, or to save work when lots of things animate at once. Animations keep their speed and still finish on time, they just move in fewer steps. For example, at `10` a one-second tween updates 10 times instead of 60.

Must be above `0`. It can be changed at any time, and running animations pick it up on their next frame. `Rendered` states are not limited by it. Use `MaxRenderedFPS` for those.

#### `MaxRenderedFPS : number`
How many times a second `Rendered` callbacks run. Defaults to `math.huge`, which means every frame.

The callback's delta time still covers all the time since its last run, so code that scales by delta time keeps its speed. Must be above `0`, and can be changed at any time.

#### `IgnoreValueType : boolean`
When `true`, a `Value` can change type, like going from a number to a string. Defaults to `false`, where a `Value` keeps the type of its first non-nil value and errors if you set another type.

:::warning

This is unsafe. The type lock catches mistakes where they happen. Without it, a wrong type gets through `Set` and breaks something else later, like a spring that can't animate a string, or a property that rejects the value.

:::

If you turn it back off, each `Value` locks to the type it holds at that moment.

#### `CloneTableValues : boolean`
Whether a `Value` copies tables. Defaults to `true`, where `Value(Table)` stores a copy, and `TableSet`, `TableInsert`, and `TableRemove` copy each table along the path they change.

When `false`, nothing is copied. `Value(Table)` stores your table itself, and the `Table` methods edit it in place. That's faster for large or deeply nested tables, since nothing is copied on each change. The `Table` methods still tell listeners about the change.

:::warning

This is unsafe. Without copies, code that holds the table can change it without Seam knowing, so nothing updates. Calling `Set` with the same table you already gave it does nothing either, since Seam sees the same table and assumes nothing changed. Make every change through the `Table` methods. Also, `ForPairs` compares entries by `==`, so entries edited in place look unchanged to it unless you pass `IsEqual`.

:::

#### `AllowBatching : boolean`
Whether `Seam.Batch` holds updates back. Defaults to `true`, where changes made during a batch reach listeners once, when the outermost batch ends. Seam also batches each animation frame, so everything that moves in one frame updates together.

When `false`, every change goes out the moment it's made, even inside `Seam.Batch`. `Seam.Batch` still runs its callback and returns its results.

:::warning

This is unsafe for performance. A state that several changes feed into can recalculate once per change instead of once per batch, and every spring and tween in a frame notifies on its own. Turn it off to debug the order things update in, not as a default.

:::

#### `DeferUpdates : boolean`
Whether updates wait until the current code finishes. Defaults to `false`, where every `Set` updates everything that depends on it before the next line runs.

When `true`, computeds, effects, `OnChanged` callbacks, and properties driven by states update once, after the current code finishes or yields, and see the final values. It's like putting all of your code in a `Seam.Batch`.

```luau
Seam.Configure({DeferUpdates = true})

local Coins = Seam.Value(0)
local CoinText = Seam.Computed(function(Use)
	return `{Use(Coins)} coins`
end)

local Label = Seam.New("TextLabel", {Text = CoinText})

Coins:Set(5)
Coins:Set(10)

print(CoinText:Get()) -- 10 coins
print(Label.Text) -- 0 coins, until this code finishes or yields
```

`Get` on a `Value`, `Computed`, `ForPairs`, `Bezier`, `Lerp`, `Match`, `Not`, `And`, or `Or` always gives the latest value. Springs and tweens pick up a new target when the updates run, which is still before the next frame. Use [`Seam.Immediate`](/docs/API/utilities/Immediate) for a state that can't wait.

:::info

This is an early access feature, and is planned to become the default in a later version. Turn it on once, before creating any states.

:::

#### `AllowScopeReuse : boolean`
Whether a destroyed scope can be used again. Defaults to `false`, where using a destroyed scope warns and does nothing, and destroying it twice warns.

When `true`, the first use of a destroyed scope reopens it with an empty bucket, and destroying it again does nothing. An inner scope that's reopened goes back into its parent, as long as the parent hasn't been destroyed.

```luau
Seam.Configure({AllowScopeReuse = true})

local MenuScope = Seam.Scope(Seam)

MenuScope:Destroy()
local IsOpen = MenuScope:Value(false) -- Reopens MenuScope
```

:::warning

This is unsafe. The warning for a destroyed scope usually points at a bug, like a callback that outlived its UI. With reuse on, that callback quietly creates objects in a reopened scope, and they stay around until something destroys the scope again.

:::

#### `AnimationSignal : RBXScriptSignal | Signal`
The signal that springs and tweens update on. Each time it fires counts as one frame. When unset, Seam uses `PreRender` on the client and `Heartbeat` on the server.

```luau
local RunService = game:GetService("RunService")

-- After physics, so animations read where parts ended up this frame
Seam.Configure({
	AnimationSignal = RunService.PostSimulation,
})
```

Any `RunService` event works. So does a custom signal, as long as it has a `Connect` method and the connection it returns has `Disconnect`. That lets you drive animations from your own update loop, or pause them by not firing it:

```luau
local GameLoop = Signal.new() -- Any signal library with Connect and Disconnect

Seam.Configure({
	AnimationSignal = GameLoop,
})

RunService.Heartbeat:Connect(function()
	if not IsPaused then
		GameLoop:Fire()
	end
end)
```

Changing it while things are animating is fine. They move over to the new signal right away. Render events like `PreRender` never fire on the server, so don't pass them in server code. `Rendered` states are not affected.
