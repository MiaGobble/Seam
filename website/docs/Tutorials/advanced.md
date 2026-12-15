---
sidebar_position: 8
---

# Advanced
This tutorial is a guided tour of Seam's higher-level tools. Each section stands on its own, so the examples stay focused instead of forcing everything into one long flow.

## StyleSheet
`Seam.StyleSheet` lets you define reusable visual rules and apply them as a declaration. The declaration form is the primary way to use a theme in `Seam.New`.

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")

local Seam = require(ReplicatedFirst.Seam)

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

-- Create a reusable theme.
local Theme = Seam.StyleSheet.new()

-- Frames share the same base look.
Theme:Style("Frame")({
	BackgroundColor3 = Color3.fromRGB(24, 24, 28),
	BorderSizePixel = 0,
})

-- Labels use a lighter text color.
Theme:Style("TextLabel")({
	BackgroundTransparency = 1,
	TextColor3 = Color3.fromRGB(245, 245, 245),
})

local ScreenGui = Seam.New("ScreenGui", {
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	Parent = PlayerGui,

	-- Apply the stylesheet as part of construction.
	[Seam.StyleSheet] = Theme,
})
```

That declaration form is the normal way to theme something new. `Theme:Apply(root)` is still useful when the instance tree already exists and you want to style it after construction.

```luau
-- Apply the same theme later to an existing root.
Theme:Apply(ScreenGui)
```

`Theme:Unapply(root)` removes the theme and restores the original values that were changed.

## Resource
`Seam.Resource` is for async values that should expose a clear lifecycle. It starts in `Loading`, then moves to `Ready` or `Error`, and it ignores stale completions if a newer refresh happens first.

This example uses an HTTP request to fetch JSON data.

```luau
local HttpService = game:GetService("HttpService")
local Seam = require(game:GetService("ReplicatedFirst").Seam)

local Profile = Seam.Resource(function()
	local response = HttpService:RequestAsync({
		Url = "https://example.com/profile.json",
		Method = "GET",
	})

	if not response.Success then
		error(response.StatusCode)
	end

	return HttpService:JSONDecode(response.Body)
end)

-- Print the loaded data whenever it changes.
Seam.Inspect(Profile, "Profile Resource")
```

`Seam.Inspect` is a debugging aid here. It prints the state's changes for you, which is useful while you are checking that the request succeeds, the decoded value looks right, and later updates still behave correctly.

## OnAttached
A state's `OnAttached` method runs when `Seam.New` applies the state to a property. A plain read of the value does not count. That makes it good for lazy setup, telemetry, or one-time work that should only happen when something really uses the state.

```luau
local Seam = require(game:GetService("ReplicatedFirst").Seam)

local Highlight = Seam.Value(Color3.fromRGB(255, 120, 120))

-- This callback runs only when Seam.New applies Highlight to a property.
Highlight:OnAttached(function(AttachedInstance)
	print("Highlight was attached to", AttachedInstance.Name)
end)

local Button = Seam.New("TextButton", {
	Parent = script.Parent,
	Text = "Launch",
	TextColor3 = Highlight,
})
```

The callback receives the instance that triggered the attachment, so you can react to the actual consumer instead of the state object alone. If `Seam.New` never applies the state, the callback never runs. Animation states also count their target, so `Seam.Spring(Highlight, 20, 1)` runs the callback and passes the spring instead of an instance.

## Batch
`Seam.Batch` holds state updates back until several writes are done, so everything that depends on them updates once. That matters when multiple values should update together.

```luau
local Seam = require(game:GetService("ReplicatedFirst").Seam)

local NameText = Seam.Value("Loading")
local RankText = Seam.Value("Please wait")

Seam.Batch(function()
	NameText:Set("Astra")
	RankText:Set("Explorer")
end)
```

Use the callable form when you want the shortest version. `Seam.Batch.Begin()` and `Seam.Batch.End()` are the manual form when you need to span a larger block.

## Locking a Value
`Value:Lock()` is for a value that should stop being writable after setup. It stops updating any instances the value was applied to, and makes later writes error.

```luau
local Seam = require(game:GetService("ReplicatedFirst").Seam)

local LayoutMode = Seam.Value("Compact")

-- Set the configuration once.
LayoutMode:Set("Compact")

-- Freeze it after initialization.
LayoutMode:Lock()
```

This is useful for configuration values that should not drift after startup.

## Inspect
`Seam.Inspect` is best thought of as a temporary trace hook. It does not change the state or make it reactive on its own. It only watches the state and prints when the value changes, which makes it easier to debug reactive behavior without adding custom print logic everywhere.

```luau
local Seam = require(game:GetService("ReplicatedFirst").Seam)

local Counter = Seam.Value(0)

Seam.Inspect(Counter, "Counter")

Counter:Set(1)
Counter:Set(2)
```

Use it while you are checking whether a state is changing too early, not changing at all, or resolving to the wrong value. When you are done debugging, remove the `Seam.Inspect` call and keep the state logic itself.

## Takeaway
The main pattern is separation of concerns:
- `Seam.StyleSheet` handles reusable presentation
- `Seam.Resource` handles async loading and lifecycle
- `:OnAttached()` tells you when a state is actually consumed
- `Seam.Batch` groups related state updates
- `Value:Lock()` freezes a finalized configuration value
- `Seam.Inspect` helps you watch what the state system is doing

These features are usually more useful when they stay separate, and you combine them only where the behavior really needs it.
