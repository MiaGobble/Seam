---
sidebar_position: 6
---

# Using scopes
Destroying an instance doesn't destroy the states you made for it. In this example, a coin spins using `Seam.Rendered`, and that function keeps running every frame after the coin is gone:

```luau
local Coin = Seam.New("Part", {
	Size = Vector3.new(3, 3, 0.4),
	Anchored = true,
	Color = Color3.fromRGB(255, 200, 0),
	Parent = workspace,

	CFrame = Seam.Rendered(function()
		return CFrame.new(0, 5, 0) * CFrame.Angles(0, os.clock() * 2, 0)
	end),
})

Coin:Destroy() -- The Rendered is still running
```

A scope keeps track of everything you make with it, and cleans it all up together.

## Making things with a scope
Give `Seam.Scope` the Seam module, and the scope can make anything Seam can. The only change to the coin is writing `RoundScope:` where it said `Seam.`:

```luau
local RoundScope = Seam.Scope(Seam)

RoundScope:New("Part", {
	Size = Vector3.new(3, 3, 0.4),
	Anchored = true,
	Color = Color3.fromRGB(255, 200, 0),
	Parent = workspace,

	CFrame = RoundScope:Rendered(function()
		return CFrame.new(0, 5, 0) * CFrame.Angles(0, os.clock() * 2, 0)
	end),
})

RoundScope:Destroy() -- The coin is gone, and the Rendered has stopped
```

Keys like `Seam.Children` and `Seam.OnEvent` stay as they are, since the instance they're on already cleans them up.

A destroyed scope can't be used again, so make a new one for the next round.

## Scopes inside scopes
In a real round, there are lots of coins, and each one should disappear when a player touches it. Destroying `RoundScope` would remove all of them, so give each coin an inner scope:

```luau
local PlayersService = game:GetService("Players")

local RoundScope = Seam.Scope(Seam)

local function SpawnCoin(Position)
	local CoinScope = RoundScope:InnerScope()

	CoinScope:New("Part", {
		Size = Vector3.new(3, 3, 0.4),
		Anchored = true,
		CanCollide = false,
		Color = Color3.fromRGB(255, 200, 0),
		Parent = workspace,

		CFrame = CoinScope:Rendered(function()
			return CFrame.new(Position) * CFrame.Angles(0, os.clock() * 2, 0)
		end),

		[Seam.OnEvent "Touched"] = function(TouchedPart)
			if PlayersService:GetPlayerFromCharacter(TouchedPart.Parent) then
				CoinScope:Destroy() -- Only this coin
			end
		end,
	})
end

for Index = 1, 10 do
	SpawnCoin(Vector3.new(Index * 6, 5, 0))
end

task.wait(60)

RoundScope:Destroy() -- Every coin that's left
```

Destroying a scope also destroys the scopes inside it, so when the round ends, you don't have to know which coins were collected.

## Adding other things
`AddObject` puts something you didn't make with Seam in the scope, like a connection:

```luau
RoundScope:AddObject(PlayersService.PlayerRemoving:Connect(function(Player)
	print(`{Player.Name} left during the round`)
end))
```

:::warning

`Scope:New` also takes ownership of [existing instances](/docs/Tutorials/using-existing-instances), so destroying the scope destroys them too. For UI you made in Studio and want to keep, call `Seam.New` and make only the states with the scope:

```luau
Seam.New(PlayButton, {
	BackgroundColor3 = MenuScope:Spring(TargetColor, 20, 1),
})
```

:::

`SpawnCoin` is close to being a component already. The [next page](/docs/Tutorials/components) turns that idea into something you can reuse anywhere.
