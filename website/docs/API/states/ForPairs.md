---
sidebar_position: 6
---

# ForPairs
A reactive map over a table value that only recomputes entries whose keys changed.

|Type|Since|Scoped|
|----|-----|------|
|State|0.4.3|Yes|

## Constructor
```luau
Seam.ForPairs(
	TrackedValue : State | {[any] : any},
	Callback : (Use : (State | any) -> any, Index : any, EntryValue : any, EntryScope : Scope) -> any,
	IsEqual : ((OldValue : any, NewValue : any) -> boolean)?
) -> ForPairs
```

`TrackedValue` must resolve to a table.

`EntryScope` is a scope made for that one entry. It's destroyed when the entry is removed or rebuilt.

`IsEqual` is optional. When given, an entry is only rebuilt if `IsEqual(OldValue, NewValue)` returns `false`. Without it, entries are compared with `==`.

## Methods
#### `Get() -> {[any] : any}`
A table of per-key results. Read-only. Unchanged keys reuse their previous outputs.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Destroy()`
Cleans up the underlying computed state. When made with `Seam.ForPairs`, this also destroys every entry's scope. When made through a scope, that scope cleans the entries up instead.

## Usage
`ForPairs` is built on `Computed`, but only re-runs the callback for indices whose source values changed. That makes it a better fit than a full `Computed` rebuild for inventories, grids, and other keyed collections.

```luau
local Numbers = Seam.Value({1, 2, 3})

local Doubled = Seam.ForPairs(Numbers, function(Use, Index, EntryValue)
	return `{Index} = {EntryValue * 2}`
end)

print(Doubled:Get())
-- {
--   [1] = "1 = 2",
--   [2] = "2 = 4",
--   [3] = "3 = 6",
-- }

Numbers:Set({4, 5, 6})

print(Doubled:Get())
-- {
--   [1] = "1 = 8",
--   [2] = "2 = 10",
--   [3] = "3 = 12",
-- }
```

:::info

Prefer `ForPairs` over `Computed` when only some keys in a table change. A plain `Computed` rebuilds every entry on each update.

:::

The callback receives `Use`, plus the current `Index` and `EntryValue` for that key, and the `EntryScope` for that entry.

:::warning

An entry is only rebuilt when its value in `TrackedValue` changes. Reading another state through `Use` in the callback gives you its current value, but a later change to that state won't rebuild the entry. To react to another state, return a `Computed` from the callback instead. Make it with `EntryScope:Computed` when ForPairs was made through a scope, so it's cleaned up with its entry.

:::

### Cleaning up each entry
Anything you make with `EntryScope` goes away with its entry. That's useful for instances, connections, and states that belong to one item:

```luau
local Scope = Seam.Scope(Seam)
local Items = Scope:Value({"Sword", "Shield"})

local Rows = Scope:ForPairs(Items, function(Use, Index, ItemName, EntryScope)
	return EntryScope:New("TextLabel", {
		Text = ItemName,
		LayoutOrder = Index,
	})
end)

Items:Set({"Sword"}) -- The "Shield" label and its scope are destroyed
```

When ForPairs is made through a scope, each `EntryScope` is an inner scope of it, so it has the same constructors (`EntryScope:New`, `EntryScope:Value`, and so on). With plain `Seam.ForPairs`, `EntryScope` starts empty, but `AddObject` and `InnerScope` still work.

### Comparing entries yourself
A `Value` holding a table gets new tables when you change it, so `==` treats every changed entry as new, even if it looks the same. Pass `IsEqual` to decide what counts as the same entry:

```luau
local Inventory = Seam.Value({
	Sword = {Count = 1},
})

local Counts = Seam.ForPairs(Inventory, function(Use, Name, Item)
	return `{Name} x{Item.Count}`
end, function(OldItem, NewItem)
	return OldItem.Count == NewItem.Count
end)

Inventory:Set({Sword = {Count = 1}}) -- Equal, so the entry is kept
Inventory:Set({Sword = {Count = 2}}) -- Different, so the entry is rebuilt
```
