---
sidebar_position: 7
---

# Making a component
A component is a function that makes a piece of your game, like a button or a health bar, so you can use it in more than one place. It takes a scope and some properties, and returns the instance it made.

## Writing one
Here is a button component:

```luau
local function Button(Scope, Properties)
	return Scope:New("TextButton", {
		Size = UDim2.fromOffset(200, 50),
		Text = Properties.Text,
		Parent = Properties.Parent,

		[Seam.OnEvent "Activated"] = Properties.OnClick,
	})
end
```

Call it with the scope the button should belong to:

```luau
local MenuScope = Seam.Scope(Seam)

Button(MenuScope, {
	Text = "Play",
	Parent = Menu,

	OnClick = function()
		print("Playing!")
	end,
})
```

The component uses whichever scope it's given, so the code that asks for the button decides when it's cleaned up. Here, that's when `MenuScope` is destroyed.

## Giving it its own state
States made inside the function belong to that one button. This version grows when you hover over it:

```luau
local function Button(Scope, Properties)
	local IsHovered = Scope:Value(false)

	local TargetSize = Scope:Computed(function(Use)
		return if Use(IsHovered) then UDim2.fromOffset(220, 55) else UDim2.fromOffset(200, 50)
	end)

	return Scope:New("TextButton", {
		Size = Scope:Spring(TargetSize, 25, 0.6),
		Text = Properties.Text,
		Parent = Properties.Parent,

		[Seam.OnEvent "Activated"] = Properties.OnClick,

		[Seam.OnEvent "MouseEnter"] = function()
			IsHovered:Set(true)
		end,

		[Seam.OnEvent "MouseLeave"] = function()
			IsHovered:Set(false)
		end,
	})
end
```

## Passing in a state
`Text` goes straight into `Scope:New`, so it can be a string or a state. That lets the button's text change after it's made:

```luau
local IsMuted = MenuScope:Value(false)

Button(MenuScope, {
	Parent = Menu,

	Text = MenuScope:Computed(function(Use)
		return if Use(IsMuted) then "Unmute" else "Mute"
	end),

	OnClick = function()
		IsMuted:Set(not IsMuted:Get())
	end,
})
```

If your component has to read a property itself, for example inside a `Computed`, use `Use(Properties.Text)`. `Use` gives back normal values unchanged, so it works for both.

## Adding components to a scope
A scope can hold your components next to Seam's own constructors. Pass them to `InnerScope`:

```luau
local MenuScope = Seam.Scope(Seam):InnerScope({
	Button = Button,
})

MenuScope:Button({
	Text = "Play",
	Parent = Menu,
})
```

The scope passes itself in as the first argument. Any component you give this scope to can also call `Scope:Button`, so you don't have to require it in every file.

:::info

`Seam.Component` from older versions was removed in 2.0. To update an old component, turn its `Init` and `Construct` methods into one function like the ones above.

:::
