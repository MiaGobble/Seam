---
sidebar_position: 3
---

# Using states and connections
A state holds a value, and other things can react when that value changes. In this tutorial, we'll build a health bar out of a few states that react to each other.

## Holding a value
`Seam.Value` holds whatever you put in it:

```luau
local Health = Seam.Value(100)

print(Health:Get()) -- 100

Health:Set(80)

print(Health:Get()) -- 80
```

Use `Get` to read it and `Set` to change it. A `Value` keeps the type it started with, so `Health:Set("full")` errors.

## Working out a value from other states
The bar needs to know how full it is, which depends on both the health and the max health. `Seam.Computed` makes a state out of other states:

```luau
local Health = Seam.Value(100)
local MaxHealth = Seam.Value(100)

local HealthPercent = Seam.Computed(function(Use)
	return Use(Health) / Use(MaxHealth)
end)

print(HealthPercent:Get()) -- 1

Health:Set(80)

print(HealthPercent:Get()) -- 0.8
```

`Use` reads a state, and also tells the `Computed` to update when that state changes. If you call `Health:Get()` in there instead, you still get the number, but the `Computed` won't know that it should update later.

You can't call `Set` on a `Computed`, since its value always comes from the function.

## Running code on a change
Some changes need to *do* something, like play a sound. `Seam.OnChanged` runs a function each time a state changes:

```luau
local Connection = Seam.OnChanged(Health, function(_, NewHealth)
	print(`Health is now {NewHealth}`)
end)

Health:Set(60) -- Prints "Health is now 60"

Connection:Disconnect()

Health:Set(40) -- Prints nothing
```

The first parameter is there because `OnChanged` also works on instances, where it's the name of the property that changed. For a state, it's always `"Value"`, so we ignore it with `_`.

To react to more than one state, use `Seam.Effect`. It reads states with `Use` like a `Computed` does, and it also runs once right away:

```luau
Seam.Effect(function(Use)
	print(`{Use(Health)} / {Use(MaxHealth)}`)
end) -- Prints "40 / 100"

MaxHealth:Set(150) -- Prints "40 / 150"
```

## Animating a value
A bar that jumps from full to nearly empty is easy to miss. `Seam.Spring` follows a state over time, and since it's a state too, we can read it anywhere we'd read `HealthPercent`:

```luau
local AnimatedPercent = Seam.Spring(HealthPercent, 15, 1)
```

## Building the health bar
Here are all of those states driving some UI. Put it in a LocalScript:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))

local Health = Seam.Value(100)
local MaxHealth = Seam.Value(100)

local HealthPercent = Seam.Computed(function(Use)
	return Use(Health) / Use(MaxHealth)
end)

local AnimatedPercent = Seam.Spring(HealthPercent, 15, 1)

Seam.New("ScreenGui", {
	ResetOnSpawn = false,
	Parent = PlayersService.LocalPlayer:WaitForChild("PlayerGui"),

	[Seam.Children] = {
		Seam.New("Frame", {
			Size = UDim2.fromOffset(300, 30),
			Position = UDim2.fromOffset(20, 20),
			BackgroundColor3 = Color3.fromRGB(40, 40, 40),

			[Seam.Children] = {
				-- The part of the bar that shrinks
				Seam.New("Frame", {
					BackgroundColor3 = Color3.fromRGB(0, 200, 100),

					Size = Seam.Computed(function(Use)
						return UDim2.fromScale(Use(AnimatedPercent), 1)
					end),
				}),

				Seam.New("TextLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(255, 255, 255),

					Text = Seam.Computed(function(Use)
						return `{Use(Health)} / {Use(MaxHealth)}`
					end),
				}),
			},
		}),
	},
})

while Health:Get() > 0 do
	task.wait(1)
	Health:Set(Health:Get() - 20)
end
```

The loop at the bottom only touches `Health`. The bar reads the spring, so it slides, while the text reads `Health` directly, so it changes right away.

## When something isn't updating
`Seam.Inspect` prints a state each time it changes, which helps you find where a value goes wrong:

```luau
Seam.Inspect(HealthPercent, "HealthPercent")

Health:Set(50) -- Prints "SEAM_HealthPercent = 0.5"
```

If the state never prints, check the `Computed` for a `Get` that should be a `Use`.

Next, [Using declarations](/docs/Tutorials/using-declarations) covers what else you can put in `Seam.New`.
