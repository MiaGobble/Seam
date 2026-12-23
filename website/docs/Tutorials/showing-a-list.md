---
sidebar_position: 9
---

# Showing a list
Inventories, shops, and leaderboards all show one piece of UI for each entry in a table. In this tutorial, we'll make a quest log where quests can be added and finished, and each row animates in.

## Making a row for each entry
Start with the quests in a `Value`, where each quest has an ID as its key. `ForPairs` runs a function for every entry in the table, and what you return becomes a child:

```luau
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local PlayersService = game:GetService("Players")

local Seam = require(ReplicatedFirst:WaitForChild("Seam"))
local Scope = Seam.Scope(Seam)

local Quests = Scope:Value({
	CollectWood = "Collect 10 wood",
	FindKey = "Find the rusty key",
})

Scope:New("ScreenGui", {
	ResetOnSpawn = false,
	Parent = PlayersService.LocalPlayer:WaitForChild("PlayerGui"),

	[Seam.Children] = {
		Scope:New("Frame", {
			Size = UDim2.fromOffset(300, 400),
			Position = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1,

			[Seam.Children] = {
				Scope:New("UIListLayout", {
					Padding = UDim.new(0, 6),
					SortOrder = Enum.SortOrder.Name,
				}),

				Scope:ForPairs(Quests, function(Use, QuestId, Description, RowScope)
					return RowScope:New("TextButton", {
						Name = QuestId,
						Size = UDim2.new(1, 0, 0, 40),
						Text = Description,
					})
				end),
			},
		}),
	},
})
```

`RowScope` is a scope that Seam makes for each entry and destroys when the entry is removed. Make everything in the row with it.

## Adding and removing entries
Set a new table to change the list. `TableSet` does that for you, given the new value and where it goes:

```luau
Quests:TableSet("Talk to the baker", {"TalkToBaker"})
```

A row for the baker shows up, and the other two rows aren't touched. To remove a quest, set it to `nil`. Let's do that when its row is clicked:

```luau
return RowScope:New("TextButton", {
	Name = QuestId,
	Size = UDim2.new(1, 0, 0, 40),
	Text = Description,

	[Seam.OnEvent "Activated"] = function()
		Quests:TableSet(nil, {QuestId})
	end,
})
```

Changing the table directly, like `Quests:Get().FindKey = nil`, doesn't work. The `Value` still has the same table in it, so nothing knows that it changed.

## Why the keys are IDs
`ForPairs` tells rows apart by their key. If `Quests` were an array, finishing the first quest would move every other quest up by one, and each of those rows would be destroyed and made again. With IDs, only the finished quest's row goes away.

You can use an array if the entries never move, or if it only grows at the end.

## Animating rows in
Rows are only made when a quest is added, so an animation that starts inside the function plays once for each new quest. Start a spring at a height of 0 and give it a target of 40:

```luau
Scope:ForPairs(Quests, function(Use, QuestId, Description, RowScope)
	local RowSize = RowScope:Spring(UDim2.new(1, 0, 0, 0), 20, 0.7)
	RowSize:SetTarget(UDim2.new(1, 0, 0, 40))

	return RowScope:New("TextButton", {
		Name = QuestId,
		Size = RowSize,
		Text = Description,
		ClipsDescendants = true,

		[Seam.OnEvent "Activated"] = function()
			Quests:TableSet(nil, {QuestId})
		end,
	})
end),
```

The `UIListLayout` positions rows by their size, so the rows below slide down as a new one grows.

A removed row is destroyed right away, so it can't animate out by itself. If you want that, animate the row first, and call `TableSet` once the animation is done.

The quests here are written in the script. [Loading data](/docs/Tutorials/loading-data) shows how to get them from the server.
