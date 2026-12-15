---
sidebar_position: 2
---

# Children
Declares children of an instance when paired with `Seam.New`.

|Type|Since|Scoped|
|----|-----|------|
|Declaration|0.0.1|No|

## Constructor
```luau
[Seam.Children] = Instance | {Instance} | Computed
```

## Usage
```luau
Seam.New("Frame", {
	[Seam.Children] = {
		Seam.New("TextLabel", {
			Text = "Hello",
		}),
	},
})
```

A single child can be passed without wrapping it in a table:

```luau
Seam.New("Frame", {
	[Seam.Children] = Seam.New("UICorner", {}),
})
```

Numeric keys in `Seam.New`'s property table are treated as implicit children with the same behavior:

```luau
Seam.New("Frame", {
	Size = UDim2.fromScale(1, 1),

	Seam.New("TextLabel", {
		Text = "Hello",
	}),
})
```

### Reactive children

Pass a `Computed` that returns a table of instances. When the computed updates, removed children are destroyed and new ones are parented. Cleanup also runs when the parent is destroyed.

```luau
local Names = Seam.Value({"Bob", "Rob", "Billy"})

Seam.New(ExistingFrame, {
	[Seam.Children] = Seam.Computed(function(Use)
		local Labels = {}

		for _, Name in Use(Names) do
			table.insert(Labels, Seam.New("TextLabel", {
				Text = Name,
			}))
		end

		return Labels
	end),
})

Names:Set({"Jon"}) -- Old labels destroyed; one new label created
```

Only `Computed` states are treated as reactive children, not other states. `ForPairs` is built on `Computed`, so it works here too, and only rebuilds the children whose entries changed:

```luau
local Names = Seam.Value({"Bob", "Rob"})

Seam.New(ExistingFrame, {
	[Seam.Children] = Seam.ForPairs(Names, function(Use, Index, Name)
		return Seam.New("TextLabel", {
			Text = Name,
		})
	end),
})
```
