---
sidebar_position: 10
---

# Loading data
Data from the server takes a moment to arrive, and sometimes it fails. `Seam.Resource` is a state that loads its value in the background and tells you how that's going. We'll use it to show a player's coins, with a loading message and a retry button.

## Setting up the server
Add a RemoteFunction named `GetCoins` to `ReplicatedStorage`, then put this in a Script in `ServerScriptService`. It waits and fails at random, so we can see every case:

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")

ReplicatedStorage.GetCoins.OnServerInvoke = function(Player)
	task.wait(1)

	if math.random() < 0.5 then
		error("Couldn't load coins")
	end

	return 250
end
```

## Loading it
On the client, give `Resource` a function that gets the data. It's fine for it to yield, since it runs in the background:

```luau
local Coins = Seam.Resource(function()
	return ReplicatedStorage.GetCoins:InvokeServer()
end)
```

It starts loading right away. `Coins:GetStatus()` is `"Loading"` until the function finishes, then either `"Ready"` or `"Error"`. Until it's ready, `Coins:Get()` is `nil`.

## Showing what's going on
A `Computed` can turn the status into text. Reading `Coins` with `Use` is enough for it to update when the status changes as well:

```luau
local CoinsText = Seam.Computed(function(Use)
	local Amount = Use(Coins)
	local Status = Coins:GetStatus()

	if Status == "Loading" then
		return "Loading..."
	elseif Status == "Error" then
		return "Couldn't load your coins"
	end

	return `{Amount} coins`
end)
```

Always call `Use(Coins)`, even if you only need the status. Without it, the `Computed` never finds out that something changed.

`Coins:GetError()` gives you the error message. Print it for yourself instead of showing it to players.

## Trying again
`Refresh` runs the function again. Here's the full LocalScript, with a button that only shows up after a failure:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))
local Scope = Seam.Scope(Seam)

local GetCoins = ReplicatedStorage:WaitForChild("GetCoins")

local Coins = Scope:Resource(function()
	return GetCoins:InvokeServer()
end)

Scope:New("ScreenGui", {
	ResetOnSpawn = false,
	Parent = PlayersService.LocalPlayer:WaitForChild("PlayerGui"),

	[Seam.Children] = {
		Scope:New("TextLabel", {
			Size = UDim2.fromOffset(200, 50),
			Position = UDim2.fromOffset(20, 20),

			Text = Scope:Computed(function(Use)
				local Amount = Use(Coins)
				local Status = Coins:GetStatus()

				if Status == "Loading" then
					return "Loading..."
				elseif Status == "Error" then
					return "Couldn't load your coins"
				end

				return `{Amount} coins`
			end),
		}),

		Scope:New("TextButton", {
			Size = UDim2.fromOffset(200, 50),
			Position = UDim2.fromOffset(20, 80),
			Text = "Try again",

			Visible = Scope:Computed(function(Use)
				Use(Coins)

				return Coins:GetStatus() == "Error"
			end),

			[Seam.OnEvent "Activated"] = function()
				Coins:Refresh()
			end,
		}),
	},
})
```

The button hides itself while it's loading again, because the status goes back to `"Loading"`.

## Updating it later
A `Resource` only loads when it's made and when you call `Refresh`. If the server tells you about a change, like through a RemoteEvent, set the new value directly instead of asking for it again:

```luau
ReplicatedStorage.CoinsChanged.OnClientEvent:Connect(function(NewAmount)
	Coins:Set(NewAmount)
end)
```

To show a loaded table as a [list](/docs/Tutorials/showing-a-list), wrap it in a `Computed` that returns an empty table until it's ready, since `ForPairs` needs a table to work with:

```luau
local Quests = Scope:Computed(function(Use)
	return Use(LoadedQuests) or {}
end)
```
