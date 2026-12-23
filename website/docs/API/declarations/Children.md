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
[Seam.Children] = Instance | State | {Instance | State | {...}}
```

Tables can be nested, and can mix instances and states.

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

Any state can hold children. Its value can be an instance, a table, another state, or `nil` for no children. When the state updates, new children are parented and dropped ones are removed. How they're removed depends on the state:

|State|Children it drops|
|-|-|
|`Computed` and `ForPairs`|Destroyed, since the state made them|
|Everything else, such as `Value`|Unparented, so you can put them back|

If a state holds other states, children are only destroyed if every state between them and the one that dropped them is a `Computed`.

Cleanup also runs when the parent is destroyed.

#### Computed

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

`ForPairs` is built on `Computed`, so it works here too, and only rebuilds the children whose entries changed:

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

#### Value

Use a `Value` to swap between instances you want to keep:

```luau
local HomePage = Seam.New("Frame", {Name = "Home"})
local ShopPage = Seam.New("Frame", {Name = "Shop"})
local Page = Seam.Value(HomePage)

Seam.New(ExistingFrame, {
	[Seam.Children] = Page,
})

Page:Set(ShopPage) -- HomePage is unparented
Page:Set(HomePage) -- HomePage is back
```

A `Value` doesn't destroy what it drops, so destroy those instances yourself once you're done with them.

A `Value` keeps the type it started with, so to show a different number of children, start it with a table, even an empty one.

### Mixing children

Instances, states, and tables can go in the same table. Each state only updates its own children:

```luau
Seam.New(ExistingFrame, {
	[Seam.Children] = {
		Seam.New("UIListLayout", {}),
		Page,

		Seam.ForPairs(Names, function(Use, Index, Name)
			return Seam.New("TextLabel", {
				Text = Name,
			})
		end),
	},
})
```
