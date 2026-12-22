---
sidebar_position: 3
---

# How a change spreads
A change happens in two steps. First Seam marks what's affected, and then it runs it. The second step is called a flush.

## Marking
When you call `Set`, the value checks if the new value is different. If it isn't, nothing else happens.

If it is, every node that reads the value is marked dirty and put in a queue, sorted by rank. Nothing runs yet. Only direct readers are marked, because Seam doesn't know if the change will go any further than them.

## Flushing
The flush goes through the queue from the lowest rank to the highest. Each dirty node runs, and if a computed ends up with a new value, its own readers are marked and queued. They have a higher rank, so the flush gets to them later.

That order is the reason a node never sees half of a change:

```luau
local Price = Seam.Value(10)

local Tax = Seam.Computed(function(Use)
	return Use(Price) * 0.5
end)

local Total = Seam.Computed(function(Use)
	return Use(Price) + Use(Tax)
end)

Seam.OnChanged(Total, function(_, NewTotal)
	print(NewTotal)
end)

print(Total:Get()) -- 15
Price:Set(20) -- 30
```

`Total` reads `Price` directly and through `Tax`. If it ran the moment `Price` changed, it would add the new price to the old tax, print 25, and then run a second time to print 30. Since `Tax` has a lower rank, it goes first, and `Total` runs once with both new values.

## Stopping early
A computed that runs and gets the same result doesn't tell anyone. Everything after it is skipped.

```luau
local Health = Seam.Value(100)

local IsAlive = Seam.Computed(function(Use)
	return Use(Health) > 0
end)

Seam.Effect(function(Use)
	print(Use(IsAlive))
end) -- true

Health:Set(50) -- Nothing prints, since IsAlive is still true
Health:Set(0) -- false
```

This is the cheapest way to speed up a heavy effect or computed: put a small computed in front of it that only changes when it needs to.

Values are compared with `==`. Two tables with the same contents are still different tables, so a computed that builds a new table each time always counts as changed.

## Changing a state inside a callback
If an effect or an `OnChanged` callback sets a state, the readers of that state join the flush that's already running. A second flush doesn't start inside the first one.

A node that's running can't be queued by its own change, so an effect that sets a value it also reads doesn't loop. Two effects that keep setting each other's values do. Seam has no limit that would stop them, so your game would freeze.

## When something errors
If an effect or a computed errors during a flush, the error goes to the output and the rest of the queue still runs. A computed that errors keeps its last value. Either one runs again the next time something it reads changes.
