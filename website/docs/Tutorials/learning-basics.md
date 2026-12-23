---
sidebar_position: 2
---

# Learning the basics
In this tutorial, we'll make a square that chases your mouse. It only takes three parts of Seam: `Seam.New`, `Seam.Rendered`, and `Seam.Spring`.

Once you finish, you should have something like this:

![](/img/tutorials/learning-basics/final-result.gif)

You'll need Seam in `ReplicatedFirst`. If it isn't there yet, see [How to download](/docs/getting-started).

## Making the square
Make a LocalScript in `ReplicatedFirst` and put this in it:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local UserInputService = game:GetService("UserInputService")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))

local PlayerGui = PlayersService.LocalPlayer:WaitForChild("PlayerGui")

local Gui = Seam.New("ScreenGui", {
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	Parent = PlayerGui,
})

local ChasingSquare = Seam.New("Frame", {
	Size = UDim2.fromOffset(50, 50),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(255, 0, 0),
	BorderSizePixel = 0,
	Parent = Gui,
})
```

`Seam.New` makes an instance and sets its properties. So far it does the same thing as `Instance.new` followed by a line for each property. If you press play, the square sits in the top-left corner:

![](/img/tutorials/learning-basics/making-square.png)

## Following the mouse
The difference is that a property in `Seam.New` can also be a *state*. A state holds a value that changes over time, and Seam updates the property whenever it does.

The mouse can move on any frame, so we'll use `Seam.Rendered`, a state that runs a function every frame and holds what it returned. Add this above the square:

```luau
local MousePosition = Seam.Rendered(function()
	local MouseLocation = UserInputService:GetMouseLocation()

	return UDim2.fromOffset(MouseLocation.X, MouseLocation.Y)
end)
```

Then give it to the square as its `Position`:

```luau
local ChasingSquare = Seam.New("Frame", {
	Position = MousePosition,

	-- The other properties stay the same
})
```

Now the square is locked to your mouse:

![](/img/tutorials/learning-basics/lock-to-mouse.gif)

## Making it chase
A spring is a state that follows another state, but takes time to catch up. Put one between the mouse and the square:

```luau
local SquarePosition = Seam.Spring(MousePosition, 5, 0.5)

local ChasingSquare = Seam.New("Frame", {
	Position = SquarePosition,

	-- The other properties stay the same
})
```

The `5` is how fast it moves and the `0.5` is how much it bounces. [Animating with Seam](/docs/Tutorials/animating) covers both in detail.

## Tidying up
Setting `Parent` on everything gets hard to follow once there are more than a few instances. `Seam.Children` lets you write the square inside the ScreenGui instead, so the code has the same shape as the Explorer. The square brackets are there because `Seam.Children` is a key made by Seam, not the name of a property.

Here's the final script:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local UserInputService = game:GetService("UserInputService")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))

local PlayerGui = PlayersService.LocalPlayer:WaitForChild("PlayerGui")

local MousePosition = Seam.Rendered(function()
	local MouseLocation = UserInputService:GetMouseLocation()

	return UDim2.fromOffset(MouseLocation.X, MouseLocation.Y)
end)

Seam.New("ScreenGui", {
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	Parent = PlayerGui,

	[Seam.Children] = {
		Seam.New("Frame", {
			Size = UDim2.fromOffset(50, 50),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 0, 0),
			BorderSizePixel = 0,
			Position = Seam.Spring(MousePosition, 5, 0.5),
		}),
	},
})
```

`Rendered` runs every single frame, which is right for a mouse but wasteful for things that change now and then. Next, we'll look at [states you change yourself](/docs/Tutorials/states-and-connections).
