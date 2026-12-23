---
sidebar_position: 1
---

# How Seam works
::: warning
You don't need these pages to use Seam. Read them if you want to know why something updates when it does, if you're chasing a bug, or if you want to change Seam's source.
:::

Everything in Seam comes down to one idea: **states know who reads them.** When a state changes, Seam already has the list of what depends on it, so it never has to search or check anything else.

## One change, start to finish
Here's a value, a computed that reads it, and a label that shows the result:

```luau
local Coins = Seam.Value(0)

local CoinText = Seam.Computed(function(Use)
	return `{Use(Coins)} coins`
end)

local Label = Seam.New("TextLabel", {
	Text = CoinText,
})

Coins:Set(5)
print(Label.Text) -- 5 coins
```

When `Coins:Set(5)` runs:

1. `Coins` compares `5` to its old value. They're different, so it tells the graph it changed.
2. The graph marks everything that reads `Coins` as dirty. Here, that's `CoinText`.
3. `CoinText` runs its callback again and gets `"5 coins"`.
4. That's different from its old result, so `CoinText` tells the graph that it changed too.
5. The label's `Text` is set.

By default, all of that happens inside the `Set` call. By the time the next line runs, the label is up to date.

## The parts
|Part|What it does|Page|
|----|------------|----|
|Graph|Remembers which state reads which|[The graph](/docs/Internals/the-graph)|
|Scheduler|Runs what a change affects, in the right order|[How a change spreads](/docs/Internals/how-a-change-spreads)|
|Tracking|Turns each `Use` call into a link|[How Use finds dependencies](/docs/Internals/how-use-works)|
|Pull|Runs a computed when you read it|[Why computeds are lazy](/docs/Internals/lazy-computeds)|
|Batch and deferral|Decide when the updates run|[When updates run](/docs/Internals/when-updates-run)|
|Animation scheduler|Moves every spring and tween once per frame|[How animations work](/docs/Internals/how-animations-work)|
|Bindings|Copy a state onto an instance's property|[How states reach instances](/docs/Internals/how-states-reach-instances)|
|Buckets|Remember what to clean up|[How scopes clean up](/docs/Internals/how-scopes-clean-up)|

## Where the code is
Everything you call, like `Seam.Value` and `Seam.New`, is in [`src/Constructors`](https://github.com/MiaGobble/Seam/tree/main/src/Constructors). What they share is in [`src/Modules`](https://github.com/MiaGobble/Seam/tree/main/src/Modules), and the graph has its own folder there. Each graph file starts with a comment that explains its job.

:::warning

Don't build your game on anything described here. Fields like `__SEAM_VALUE` and modules like `Graph` can change in any version. The [API pages](/docs/API/declarations/New) cover what's safe to rely on.

:::
