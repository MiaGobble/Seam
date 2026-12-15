---
sidebar_position: 7
---

# Making a component
A component in Seam is just a function. It takes a scope and some properties, and returns the instance it made. There's no special class or wrapper to learn: if you can write a function, you can write a component.

Components are how you make reusable things, like buttons, health bars, or moving platforms.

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

Call it like any other function, giving it the scope it should live in:

```luau
local MainScope = Seam.Scope(Seam)

Button(MainScope, {
	Text = "Play",
	Parent = Menu,
	OnClick = function()
		print("Playing!")
	end,
})
```

Since the button is made with `Scope:New`, it belongs to that scope. Destroy the scope and the button goes with it.

## Giving a component its own state
States made inside the component belong to the same scope, so they're cleaned up with it too. This button grows when hovered:

```luau
local function Button(Scope, Properties)
	local IsHovered = Scope:Value(false)

	local Size = Scope:Spring(Scope:Computed(function(Use)
		return if Use(IsHovered) then UDim2.fromOffset(220, 55) else UDim2.fromOffset(200, 50)
	end), 25, 0.6)

	return Scope:New("TextButton", {
		Size = Size,
		Text = Properties.Text,
		Parent = Properties.Parent,

		[Seam.OnEvent "MouseEnter"] = function()
			IsHovered:Set(true)
		end,

		[Seam.OnEvent "MouseLeave"] = function()
			IsHovered:Set(false)
		end,

		[Seam.OnEvent "Activated"] = Properties.OnClick,
	})
end
```

Every button you make gets its own `IsHovered` and its own spring. Nothing is shared between them unless you pass it in through `Properties`.

## Calling it from the scope
In [Using scopes](/docs/Tutorials/using-scopes), you saw that a scope can hold your own functions. Put your component in a scope and you can call it like a built-in, with the scope passed in for you:

```luau
local MainScope = Seam.Scope(Seam):InnerScope({
	Button = Button,
})

MainScope:Button({
	Text = "Play",
	Parent = Menu,
})
```

`InnerScope` keeps everything from Seam and adds `Button` on top, so `MainScope:New`, `MainScope:Value`, and the rest still work.

## Removing one component at a time
Destroying a scope removes everything in it. If you only want to remove one button, give it an inner scope of its own:

```luau
local ButtonScopes = {}

for Index = 1, 3 do
	ButtonScopes[Index] = MainScope:InnerScope()

	Button(ButtonScopes[Index], {
		Text = `Option {Index}`,
		Parent = Menu,
	})
end

ButtonScopes[2]:Destroy() -- Only the second button and its states are gone
MainScope:CleanInnerScopes() -- Every button is gone, but MainScope still works
```

And that's components! If you used `Seam.Component` in an older version of Seam, it has been removed. Turn your `Init` and `Construct` methods into a function like the ones above.
