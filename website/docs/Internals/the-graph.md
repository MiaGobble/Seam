---
sidebar_position: 2
---

# The graph
The graph is Seam's record of what reads what. It isn't one big object. It's a set of links stored on the states themselves.

## Sources and nodes
There are two kinds of things in the graph:

* **Sources** hold a value and don't read anything through the graph. `Value`, `Spring`, `Tween`, and `Rendered` are sources.
* **Nodes** read other states and run when those change. `Computed`, `ForPairs`, and `Effect` are nodes. So is every `OnChanged` callback, and every property driven by a state.

A computed is both. It reads states like a node, and other nodes can read it like a source.

It might look odd that springs are sources, since a spring follows another state. A spring gets a new target when that state changes, but its value changes later, frame by frame, on its own clock. To the graph, each of those frames is a new change that starts at the spring.

## Links go both ways
Each link is stored on both ends. A source has a `Dependents` list of the nodes that read it, which is how a change finds its readers. A node lists the sources it reads, which is how it can unlink itself later.

```text
Coins.Dependents = { CoinText }
CoinText         = { Coins, 1 }
```

The `1` is where `CoinText` sits in `Coins.Dependents`. Because of that number, unlinking doesn't have to search a source's readers. The last reader in the list moves into the gap, and the list gets one shorter. That matters for something like a theme color, which can have hundreds of readers.

A source that nothing has read has no `Dependents` list at all, so an unused `Value` costs one table.

## Ranks
Every node has a rank, which is how far it is from a source. A `Value` counts as 0. A node's rank is one more than the highest rank it reads.

```text
Price (0) ──> Tax (1) ──────> Total (2) ──> TextLabel.Text (3)
  └───────────────────────────────^
```

`Total` reads both `Price` and `Tax`. `Tax` is rank 1, so `Total` is rank 2. Seam runs lower ranks first, so `Tax` is always finished by the time `Total` needs it. [How a change spreads](/docs/Internals/how-a-change-spreads) covers why that's important.

If a node starts reading something with a higher rank, its own rank goes up, and so do the ranks of everything that reads it. Ranks never go back down. A rank that's too high still runs in a correct order, so lowering it would be work for nothing.

## The state is the node
Most reactive libraries make a separate object to track each state. In Seam, a computed's rank, status, and links are on the same table as its `Get` method. There's one table to create and one to clean up.

States don't use metatables either. A computed is a `table.clone` of a template that already has every field, and its methods are plain functions in that table.

There's no signal behind `OnChanged` for states. The callback is a node in the graph, and the connection you get back is that same node.
