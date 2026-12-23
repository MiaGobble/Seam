---
sidebar_position: 5
---

# Why computeds are lazy
A computed doesn't run when you create it. It runs when something needs its value.

```luau
local Number = Seam.Value(2)

local Doubled = Seam.Computed(function(Use)
	print("Running")
	return Use(Number) * 2
end)

print("Created") -- Created
print(Doubled:Get()) -- Running, then 4
print(Doubled:Get()) -- 4
```

The second `Get` doesn't run the callback. Nothing changed, so the stored value is still right.

Effects are the opposite. They exist to *do* something, so they run once right away, and again on every change.

## Watched and unwatched
What happens after a change depends on whether anything is reading the computed.

* **Something reads it**, like an effect, a property, an `OnChanged` callback, or another computed. It runs during the flush, so its readers get the new value.
* **Nothing reads it.** It's marked dirty and left alone until you call `Get`.

An unwatched computed can have its sources change a hundred times and only run once, when you finally read it:

```luau
local Number = Seam.Value(1)
local Runs = 0

local Doubled = Seam.Computed(function(Use)
	Runs += 1
	return Use(Number) * 2
end)

Doubled:Get()

for Index = 1, 100 do
	Number:Set(Index)
end

print(Doubled:Get(), Runs) -- 200 2
```

"Watched" only looks one step ahead. A computed that's read by another computed counts as watched, even if nothing reads that second one.

## Reading during a batch
While a [batch](/docs/Internals/when-updates-run) is open, a change has only reached its direct readers. A computed two steps away doesn't know yet that it's out of date.

If you read it anyway, Seam goes up through everything it depends on and runs whatever is dirty, lowest rank first. Then it gives you the value. You always get the latest one, but these reads cost more than reads outside of a batch. A computed that doesn't read any other computeds skips the check, since a change marks it right away.

## Very long chains
Reading a computed can run another computed, which can run another, and so on. Luau limits how deep calls like that can go, and a chain of a few hundred computeds would hit it.

After 128 levels, Seam moves the rest of the chain into a new coroutine, which starts with a fresh call stack. When that one fills up, it makes another. Chains that long are rare, but they work.
