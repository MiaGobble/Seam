---
sidebar_position: 8
---

# Animating with Seam
In the first tutorial, we made a square chase your mouse with a spring, but skipped over what the spring's numbers meant. Here, we'll cover those while building an animated menu, starting from one plain button.

We'll be using scopes the whole way through and a component near the end, so read [Using scopes](/docs/Tutorials/using-scopes) and [Making a component](/docs/Tutorials/components) first if you haven't.

## Making the button
Put this in a LocalScript. It makes a button in the middle of the screen that gets 20 pixels wider when your mouse is over it:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))
local Scope = Seam.Scope(Seam)

local Gui = Scope:New("ScreenGui", {
	ResetOnSpawn = false,
	Parent = PlayersService.LocalPlayer:WaitForChild("PlayerGui"),
})

local HoverTarget = Scope:Value(0) -- 1 while the mouse is over the button

Scope:New("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Text = "Play",
	Parent = Gui,

	Size = Scope:Lerp(HoverTarget, UDim2.fromOffset(200, 50), UDim2.fromOffset(220, 56)),

	[Seam.OnEvent "MouseEnter"] = function()
		HoverTarget:Set(1)
	end,

	[Seam.OnEvent "MouseLeave"] = function()
		HoverTarget:Set(0)
	end,
})
```

`Scope:Lerp` picks a size somewhere between the two you give it, depending on `HoverTarget`. A value of `0` is the small size and `1` is the big one. `HoverTarget` is a number instead of a boolean because a number can also be *halfway*, and the animation needs those in-between sizes.

If you press play and hover over it, the size changes instantly.

## Making it springy
To animate the change, we put a spring between the value and the size. Add it under `HoverTarget`, then change the `Lerp` to read `Hover` instead:

```luau
local HoverTarget = Scope:Value(0)
local Hover = Scope:Spring(HoverTarget, 20, 0.5)

-- And in the button:
Size = Scope:Lerp(Hover, UDim2.fromOffset(200, 50), UDim2.fromOffset(220, 56)),
```

When `HoverTarget` changes to `1`, `Hover` takes a moment to get there, and the button's size follows it the whole way. Try flicking your mouse on and off the button really fast. The spring keeps its momentum when it has to turn around, which is why it doesn't jump or restart like a `TweenService` tween would.

The `20` is the speed. Try `5` to see the button drift up to size, then `40` to see it get there almost right away.

The `0.5` is the dampening, which controls the bounce. At `0.5` the button grows slightly too big before it settles, and the closer you get to `0`, the longer it wobbles (at exactly `0` it never stops). Setting it to `1` gets rid of the bounce completely. Going higher than `1` only makes the spring slower to arrive.

## Changing the color too
`Hover` is only a number, so the same spring can also change the button's color and tilt it a little:

```luau
AutoButtonColor = false, -- Roblox darkens buttons on hover, which would fight with ours

Size = Scope:Lerp(Hover, UDim2.fromOffset(200, 50), UDim2.fromOffset(220, 56)),
BackgroundColor3 = Scope:Lerp(Hover, Color3.fromRGB(40, 40, 40), Color3.fromRGB(0, 120, 220)),
Rotation = Scope:Lerp(Hover, 0, 3),
```

You could make a separate spring for each property, but then you'd have three sets of numbers to keep the same.

## Reacting to clicks
A click should knock the button around for a moment without changing the size it settles at, so instead of setting `HoverTarget`, we give the spring a shove:

```luau
[Seam.OnEvent "Activated"] = function()
	Hover:SetVelocity(20)
end,
```

The button pops outward, and since the target is still `1`, the spring brings it back. If you'd rather have it look pushed in, use a negative number.

## Turning it into a menu
Let's move all of this into a component and make three of them. We also want them to slide in from the left side of the screen when the menu opens, which works the same way as hovering did: a target that's `0` or `1`, a spring, and a `Lerp` for the position.

If we do only that, all three buttons slide in as one big block. To bring them in one at a time, put a `Delay` in front of the spring:

```luau
local Open = Scope:Spring(Scope:Delay(OpenTarget, Index * 0.06), 15, 0.7)
```

`Delay` copies whatever `OpenTarget` does, just a bit later. The first button waits 0.06 seconds, the second waits 0.12, and so on down the list.

Here's everything put together:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))
local Scope = Seam.Scope(Seam)

local Gui = Scope:New("ScreenGui", {
	ResetOnSpawn = false,
	Parent = PlayersService.LocalPlayer:WaitForChild("PlayerGui"),
})

local OpenTarget = Scope:Value(0) -- 1 while the menu is open

local function MenuButton(Scope, Properties)
	local Index = Properties.Index
	local HoverTarget = Scope:Value(0) -- 1 while the mouse is over the button
	local Hover = Scope:Spring(HoverTarget, 20, 0.5)
	local Open = Scope:Spring(Scope:Delay(OpenTarget, Index * 0.06), 15, 0.7)

	return Scope:New("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		Text = Properties.Text,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Parent = Gui,

		Position = Scope:Lerp(Open, UDim2.fromOffset(-150, Index * 70), UDim2.fromOffset(150, Index * 70)),
		Size = Scope:Lerp(Hover, UDim2.fromOffset(200, 50), UDim2.fromOffset(220, 56)),
		BackgroundColor3 = Scope:Lerp(Hover, Color3.fromRGB(40, 40, 40), Color3.fromRGB(0, 120, 220)),
		Rotation = Scope:Lerp(Hover, 0, 3),

		[Seam.OnEvent "MouseEnter"] = function()
			HoverTarget:Set(1)
		end,

		[Seam.OnEvent "MouseLeave"] = function()
			HoverTarget:Set(0)
		end,

		[Seam.OnEvent "Activated"] = function()
			Hover:SetVelocity(20)
		end,
	})
end

for Index, Text in {"Play", "Shop", "Settings"} do
	MenuButton(Scope, {
		Index = Index,
		Text = Text,
	})
end

task.wait(1)
OpenTarget:Set(1)
```

Setting `OpenTarget` back to `0` slides the menu out again, which you could do from a close button or a keybind.

## What about tweens?
We used springs for this menu because players move their mouse on and off buttons constantly, and a tween loses its momentum each time that happens.

Use a tween when you need to know how long something takes. Say you want the screen to fade to black in exactly half a second before teleporting the player. A spring can't promise that, but this can:

```luau
local Fade = Scope:Tween(FadeTarget, TweenInfo.new(0.5))
```

You'd use `Fade` in a `Lerp` or a property the same way we used `Hover`.

## Messing around with it
Here are a few one-line changes you can make to the menu with Seam's other animation states:

```luau
-- Each button slides in at a slightly different speed
local Open = Scope:Spring(Scope:Delay(OpenTarget, Index * 0.06), 15, 0.7):RandomizeSpeed(0.3)

-- The hover animation looks like stop motion
local Hover = Scope:Hold(Scope:Spring(HoverTarget, 20, 0.5), 0.08)

-- The buttons swoop in along a curve
Position = Scope:Bezier(Open, UDim2.fromOffset(-150, 0), UDim2.fromOffset(150, 0), UDim2.fromOffset(150, Index * 70)),
```

If you try the stop-motion one, take out the `SetVelocity` line, since a [`Hold`](/docs/API/states/Hold) only copies the spring and can't be shoved. The curve also stops at the end instead of bouncing past it, because [`Bezier`](/docs/API/states/Bezier) never goes beyond its last point.

For animations that play on their own, like a loading icon, take a look at [`Sequenced`](/docs/API/states/Sequenced).
