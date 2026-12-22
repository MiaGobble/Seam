---
sidebar_position: 6
---

# When updates run
By default, a flush runs inside the `Set` call that caused it. There are two ways to hold it back: batches and deferral.

## By default
Every `Set` flushes before the next line runs. This is easy to reason about, but two changes in a row mean two flushes:

```luau
local First = Seam.Value("Mia")
local Last = Seam.Value("Smith")

Seam.Effect(function(Use)
	print(Use(First), Use(Last))
end) -- Mia Smith

First:Set("Kiwi") -- Kiwi Smith
Last:Set("Bird") -- Kiwi Bird
```

"Kiwi Smith" was never a name you wanted, but the effect saw it.

## Batches
`Seam.Batch` counts how many batches are open. While that number is above 0, changes still mark and queue their readers, but nothing runs. When the outermost batch ends, there's one flush.

```luau
local First = Seam.Value("Mia")
local Last = Seam.Value("Smith")

Seam.Effect(function(Use)
	print(Use(First), Use(Last))
end) -- Mia Smith

Seam.Batch(function()
	First:Set("Kiwi")
	Last:Set("Bird")
end) -- Kiwi Bird
```

A dirty node can't be marked twice, so ten changes to the same value still queue its readers once. If your callback errors, the batch ends, the updates run, and then the error reaches you.

## Deferral
With [`DeferUpdates`](/docs/API/utilities/Configure#deferupdates-boolean) on, the first change asks Roblox to run the flush with `task.defer`. Changes after that see that a flush is on its way and only add to the queue. The flush runs once your code finishes or yields.

It's like a batch around everything you write, without having to write it. The catch is that a property or an effect hasn't updated yet on the next line. Computeds are still up to date when you read them, for [the same reason they are in a batch](/docs/Internals/lazy-computeds#reading-during-a-batch).

Springs and tweens are the exception. They already move together in one batch per frame, so that flush runs right after they move instead of being deferred.

## Immediate states
[`Seam.Immediate`](/docs/API/utilities/Immediate) marks a state so its changes flush without waiting. The mark also goes to everything the state reads. An immediate computed can only be on time if a change to its sources is on time too.

A flush always runs the whole queue. There's no way to run only part of it and still promise the right order, so an immediate change also sends out everything else that was waiting.

A batch still wins over both. If one is open, nothing runs until it ends.
