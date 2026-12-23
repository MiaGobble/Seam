---
sidebar_position: 4
---

# Using declarations
The table you give `Seam.New` can hold more than properties. It also takes *declarations*, which are special keys for things like children, events, and attributes. We'll add them one at a time to a part with a smiley face on it.

This page uses `Value`, `Spring`, and `OnChanged`, which are covered in [Using states and connections](/docs/Tutorials/states-and-connections).

## Children
Make a part, and put a decal inside it with `Seam.Children`:

```luau
local MyPart = Seam.New("Part", {
	Size = Vector3.new(5, 5, 5),
	Anchored = true,
	Position = Vector3.new(0, 5, 0),
	Color = Color3.fromRGB(255, 100, 100),
	Parent = workspace,

	[Seam.Children] = {
		Seam.New("Decal", {
			Texture = "rbxassetid://32012505",
			Face = Enum.NormalId.Front,
		}),
	},
})
```

![](/img/tutorials/states-and-connections/making-part.png)

`Seam.Children` can also hold a state, which adds and removes children as it changes. [Showing a list](/docs/Tutorials/showing-a-list) uses that.

## States as properties
Any property can be a state. To make the part float up and down, set its `Position` to a spring:

```luau
local PartPosition = Seam.Value(Vector3.new(0, 5, 0))

local MyPart = Seam.New("Part", {
	Position = Seam.Spring(PartPosition, 2, 0.1),

	-- The rest stays the same
})

while true do
	task.wait(2)
	PartPosition:Set(Vector3.new(0, 6, 0))
	task.wait(2)
	PartPosition:Set(Vector3.new(0, 5, 0))
end
```

![](/img/tutorials/states-and-connections/floating-part.gif)

The loop only says where the part should be. The low dampening of `0.1` is what makes it bob.

## Events
`Seam.OnEvent` connects to an event by name. The function gets the same arguments the event normally gives. This makes the part change color when it's clicked, using a `ClickDetector`:

```luau
local PartColor = Seam.Value(Color3.fromRGB(255, 100, 100))

local MyPart = Seam.New("Part", {
	Color = Seam.Spring(PartColor, 15, 1),

	[Seam.Children] = {
		Seam.New("ClickDetector", {
			[Seam.OnEvent "MouseClick"] = function(PlayerWhoClicked)
				print(`{PlayerWhoClicked.Name} clicked the part`)
				PartColor:Set(Color3.fromHSV(math.random(), 0.6, 1))
			end,
		}),

		-- The decal goes here too
	},

	-- The rest stays the same
})
```

## Following a property
So far, states have been changing the part. `Seam.FollowProperty` goes the other way, and updates a `Value` when something else changes a property, like a player's tool or you in the Properties window:

```luau
local CurrentColor = Seam.Value(Color3.fromRGB(0, 0, 0))

local MyPart = Seam.New("Part", {
	Color = Color3.fromRGB(255, 100, 100),

	[Seam.FollowProperty "Color"] = CurrentColor,

	-- The rest stays the same
})

Seam.OnChanged(CurrentColor, function(_, NewColor)
	warn("The color changed! Here is the new color:")
	print(NewColor)
end)
```

![](/img/tutorials/states-and-connections/follow-property.gif)

## Attributes
`Seam.Attribute` sets an attribute, and it takes a state the same way a property does. `Seam.FollowAttribute` is the attribute version of `FollowProperty`:

```luau
local CurrentAttributeValue = Seam.Value("")

local MyPart = Seam.New("Part", {
	[Seam.Attribute "TestAttribute"] = "Swaggy",
	[Seam.FollowAttribute "TestAttribute"] = CurrentAttributeValue,

	-- The rest stays the same
})

Seam.OnChanged(CurrentAttributeValue, function(_, NewValue)
	warn("The attribute changed! Here is the new value:")
	print(NewValue)
end)
```

![](/img/tutorials/states-and-connections/follow-attribute.gif)

## Removing it after a while
`Seam.Lifetime` destroys the instance after a number of seconds, which is handy for effects and dropped items. This part is gone after 5 seconds:

```luau
local MyPart = Seam.New("Part", {
	[Seam.Lifetime] = 5,

	-- The rest stays the same
})
```

![](/img/tutorials/states-and-connections/lifetime.gif)

The API section has a page for each declaration, including the ones we didn't use here: [`Tags`](/docs/API/declarations/Tags), [`Destroyed`](/docs/API/declarations/Destroyed), and [`StyleSheet`](/docs/API/declarations/StyleSheet).
