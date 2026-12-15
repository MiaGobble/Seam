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
	SomeOption = true,
})
```

Each call only changes the keys you pass. Options from earlier calls that you leave out keep their value. Settings apply to all of Seam, so call it once, early, before creating states.

:::info

There are no options yet. `Configure` stores what you give it, but nothing in Seam reads it so far. Options will be listed here as they're added.

:::
