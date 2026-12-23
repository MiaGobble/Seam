---
sidebar_position: 8
---

# How states reach instances
`Seam.New` runs once. It creates the instance, connects your states to it, and hands it back. After that, the states change the instance directly.

There's no virtual copy of your UI, and nothing gets compared or rebuilt. When a state drives `Size`, a change to it sets `Size` and touches nothing else.

## What New does with each property
`Seam.New` goes through your table and looks at each key and value:

|You wrote|What happens|
|---------|------------|
|`Text = "Hello"`|The property is set|
|`Text = SomeState`|The property is bound to the state|
|`[Seam.Children] = {...}`|The key's own code runs, with the instance and your value|
|A child with no key|It's parented to the instance|

Luau doesn't promise an order for named keys in a table, so don't rely on one property being set before another. That includes `Parent`.

## Bindings
Binding a property sets it once, and then adds a node to the graph that sets it again whenever the state changes. It's the same kind of node `OnChanged` creates.

Setting a property is slow compared to Luau code, since it has to go through the engine. The binding remembers the last value it wrote and skips the write if the new one is the same.

If the state's value is the wrong type for the property, like a number for `Text`, Seam warns you and leaves the property alone.

A state has one binding per property on an instance. Binding the same state to the same property again replaces the old binding.

## Special keys
Keys like `Seam.Children` and `Seam.Tags` come with a short description that tells `New` they're allowed as a key. `New` doesn't know any of them by name. It checks the description and calls the key.

Keys that take a name, like `Seam.OnEvent "Activated"`, work a bit differently. Calling `Seam.OnEvent` gives you a small object that remembers "Activated", and `New` calls `Bind` on it. That object keeps track of each instance it's bound to, so binding it to the same instance twice doesn't connect the event twice.

## When the instance is destroyed
Seam listens for `Destroying` once per instance, no matter how many properties are bound to it. When it fires, all of the instance's bindings are removed from the graph, and your states stop holding on to them.

This only happens if the instance is really destroyed. Setting `Parent` to `nil` doesn't count, so the bindings stay and keep updating it.
