---
sidebar_position: 4
---

# How Use finds dependencies
You never list what a computed depends on. Seam finds out by running your callback and watching what you pass to `Use`.

## What Use does
While a callback runs, Seam remembers which node it belongs to. `Use(State)` returns the state's current value, and notes that this node read it. If you pass something that isn't a state, you get it back unchanged, so a component can call `Use` on a property without caring if it's a state or a plain value.

When the callback finishes, the noted states become the node's sources.

`State:Get()` returns the same value but notes nothing:

```luau
local Name = Seam.Value("Kiwi")
local Color = Seam.Value("green")

local Description = Seam.Computed(function(Use)
	return `{Use(Name)} is {Color:Get()}`
end)

print(Description:Get()) -- Kiwi is green

Color:Set("brown")
print(Description:Get()) -- Kiwi is green

Name:Set("Potato")
print(Description:Get()) -- Potato is brown
```

Changing `Color` does nothing, since `Description` never told Seam that it cares. When `Name` changes, the callback runs again and happens to pick up the new color.

## Dependencies can change
Reads are noted on every run, so a node only depends on what it read last time:

```luau
local IsShowingScore = Seam.Value(true)
local Score = Seam.Value(10)

Seam.Effect(function(Use)
	if Use(IsShowingScore) then
		print(`Score: {Use(Score)}`)
	else
		print("Hidden")
	end
end) -- Score: 10

IsShowingScore:Set(false) -- Hidden
Score:Set(20) -- Nothing prints
IsShowingScore:Set(true) -- Score: 20
```

While the score is hidden, the effect never reaches `Use(Score)`, so it isn't linked to `Score` and doesn't run for it.

## Why it's fast
Most callbacks read the same states in the same order every time. Seam is built around that.

A node keeps its sources in the order it read them. On the next run, each `Use` is compared to the next source in that list. If every read matches, the links are already right, and Seam doesn't touch them. That's one comparison per read, with no tables created.

At the first read that doesn't match, Seam starts collecting the rest in a new list. Once the callback finishes, it keeps the links that matched, adds the new ones, and removes the ones that weren't read.

So reading states in a steady order is a little cheaper than shuffling them. You don't need to plan around it, but it's why switching branches costs less when the `if` is near the end of a callback than at the top.
