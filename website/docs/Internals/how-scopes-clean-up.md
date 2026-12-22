---
sidebar_position: 9
---

# How scopes clean up
A scope is a list of things to clean up, with Seam's constructors attached to it. `Scope:Value(0)` does the same thing as `Seam.Value(0)`, and then adds the result to the list.

## Why you need one
The graph [links both ways](/docs/Internals/the-graph#links-go-both-ways). If a computed reads a value, that value has the computed in its `Dependents` list. As long as the value is around, so is the computed, along with everything its callback uses.

That's what you want for UI that stays on screen. It's a leak if you make a new menu each time the player opens it, and every one of them reads the same long-lived `Coins` value. The old menus' computeds stay linked and keep running.

Destroying a computed, an effect, or an `OnChanged` connection unlinks it:

```luau
local Coins = Seam.Value(0)
local MenuScope = Seam.Scope(Seam)

MenuScope:Effect(function(Use)
	print(`Menu shows {Use(Coins)}`)
end) -- Menu shows 0

Coins:Set(5) -- Menu shows 5
MenuScope:Destroy()
Coins:Set(10) -- Nothing prints
```

`Coins` was made outside of the scope, so it keeps working. A good rule is to put things in the scope of whatever they should disappear with.

## Buckets
The list inside a scope is called a bucket. A bucket stores each object next to the function that cleans it up, so it works that out once, when you add the object:

|Object|Cleanup|
|------|-------|
|Instance|`Destroy`|
|Connection|`Disconnect`|
|Thread|`task.cancel`|
|Function|It gets called|
|Table|Its `Destroy`, `Disconnect`, `Cleanup`, `Clean`, or `Cancel` method|

If there's no way to clean something up, you get an error when you add it, not later when the scope is destroyed. Objects are cleaned up in the order they were added.

Springs and tweens use buckets internally too, for the listener on the state they follow.

## How a scope knows what to do
When you write `Scope:Computed(...)`, the scope looks up `Computed` in the table you made it with. Each Seam constructor comes with a description that says how a scope should treat it:

* Most are **allowed**. The scope calls them and adds what they return to its bucket.
* Some are **forbidden**, like `Seam.Batch`, since there's nothing to clean up. The scope errors if you try.
* `ForPairs` asks for the scope itself, so it can make an inner scope for each entry.

A function with no description is one of yours, so the scope treats it as a [component](/docs/Tutorials/components). It passes itself as the first argument, and adds what you return to its bucket.

## Inner scopes
`Scope:InnerScope()` makes a scope that's an item in its parent's bucket, so destroying the parent destroys it too. If you destroy the inner scope first, it takes itself out of the parent.

An inner scope can use everything its parent has. It only stores what you add to it, and looks up the rest in the parent.

`ForPairs` relies on this. Each entry gets its own inner scope, and when an entry is removed or changes, only that scope is destroyed.
