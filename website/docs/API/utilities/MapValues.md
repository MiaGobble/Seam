---
sidebar_position: 11
---

# MapValues
Turns a table into a table of separate `Value` states, one for each entry.

|Type|Since|Scoped|
|----|-----|------|
|Utility|2.1.0|Yes|

## Constructor
```luau
Seam.MapValues(Userdata : {[any] : any}) -> {[any] : Value}
```

`Userdata` can be an array or a dictionary. The result has the same keys, and `Userdata` isn't changed.

## Usage
It's a shorter way to make several values at once:

```luau
local Stats = Seam.MapValues({
	Health = 100,
	Coins = 0,
	Name = "Mia",
})

Seam.New(CoinLabel, {
	Text = Seam.Computed(function(Use)
		return `{Use(Stats.Coins)} coins`
	end),
})

Stats.Coins:Set(5) -- Only updates what reads Coins
```

With one `Value` holding the whole table, changing any entry updates everything that reads it. Here, each entry updates on its own.

### What it does with each entry
* Entries that are already states are kept as they are.
* A nested table becomes one `Value` holding that table. Its own entries aren't mapped.

### Adding entries later
The result is a normal table, not a state. It's made once, so adding an entry to it later won't update anything. If entries come and go, use a `Value` with [`ForPairs`](/docs/API/states/ForPairs) instead.

### Cleaning up
`Scope:MapValues` destroys every `Value` it made when the scope is destroyed. States you passed in are left alone, since something else made them.
