---
sidebar_position: 3
---

# Curved moving platform
Let's make a moving platform, similar to what you see in platformer games!

It looks like this:

![](/img/examples/moving-platform.gif)

And this is the code for it:

```luau
local PLATFORM_MOVE_TIME = 3

local ReplicatedFirst = game:GetService("ReplicatedFirst")

local Seam = require(ReplicatedFirst.Seam)
local Scope = Seam.Scope(Seam)

local StartPoint = workspace:WaitForChild("StartPoint") -- An existing part in workspace
local MidPoint = workspace:WaitForChild("MidPoint") -- An existing part in workspace
local EndPoint = workspace:WaitForChild("EndPoint") -- An existing part in workspace

-- 0 is the start and 1 is the end. It switches every 5 seconds
local AlphaTarget = Scope:Sequenced({
	{0, function()
		return 0
	end},

	{5, function()
		return 1
	end},
}, {
	Looped = true,
	LoopDelayTime = 5,
})

local AnimatedAlpha = Scope:Tween(AlphaTarget, TweenInfo.new(PLATFORM_MOVE_TIME))

Scope:New(workspace:WaitForChild("Platform"), { -- An existing part in workspace
	Position = Scope:Bezier(AnimatedAlpha, StartPoint.Position, MidPoint.Position, EndPoint.Position),
})
```
