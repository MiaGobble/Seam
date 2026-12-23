---
sidebar_position: 5
---

# Using existing instances
You don't have to build your UI in code. If you give `Seam.New` an instance instead of a class name, it uses that instance and sets the properties on it. This is called *hydrating* it.

For example, this turns the baseplate red:

```luau
Seam.New(workspace.Baseplate, {
	Color = Color3.fromRGB(255, 0, 0),
})
```

Everything you can do with a new instance works here too, including states, events, and children. Properties you leave out keep the values they had.

## Hooking up UI made in Studio
Say you designed a ScreenGui named `Menu` in `StarterGui`, with a `PlayButton` inside it. Studio decides what the button looks like, and the script only adds the behavior:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))

local PlayerGui = PlayersService.LocalPlayer:WaitForChild("PlayerGui")
local PlayButton = PlayerGui:WaitForChild("Menu"):WaitForChild("PlayButton")

local RestingColor = PlayButton.BackgroundColor3
local HoverColor = RestingColor:Lerp(Color3.new(1, 1, 1), 0.3)
local TargetColor = Seam.Value(RestingColor)

Seam.New(PlayButton, {
	BackgroundColor3 = Seam.Spring(TargetColor, 20, 1),

	[Seam.OnEvent "MouseEnter"] = function()
		TargetColor:Set(HoverColor)
	end,

	[Seam.OnEvent "MouseLeave"] = function()
		TargetColor:Set(RestingColor)
	end,
})
```

`RestingColor` is read from the button, so you can recolor it in Studio without touching the script.

Turn off `ResetOnSpawn` on the ScreenGui, or put the script inside it. Otherwise, Roblox makes a new copy of the menu each time you respawn, and the script is still holding the old one.

The next page covers [scopes](/docs/Tutorials/using-scopes), which clean up everything you've made in one go.
