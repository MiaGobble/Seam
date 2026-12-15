---
sidebar_position: 1
---

# New
Constructs a Roblox instance or hydrates an existing one.

|Type|Since|Scoped|
|----|-----|------|
|Declaration|0.0.1|Yes|

## Constructor
```luau
Seam.New(
	Class : string | Instance,
	Properties : {[any] : any},
	Scope : Scope? -- Passed automatically by Scope:New
) -> Instance
```

## Usage
`Seam.New` is the instance constructor. Pass a class name to create an instance, or an existing instance to hydrate it.

### Create or hydrate

```luau
local Frame = Seam.New("Frame", {
	Size = UDim2.fromScale(0.5, 0.5),
})

local Existing = Gui:FindFirstChild("Frame")

Seam.New(Existing, {
	Size = UDim2.fromScale(0.5, 0.5),
})
```

### Property table rules

| Key / value shape | Behavior |
|-------------------|----------|
| String key + plain value | Assigns `instance[key] = value` |
| String key + Seam state | Binds the state to that property (Value, Computed, Spring, etc.) |
| Table key with `__SEAM_INDEX` | Runs a declaration such as `Children`, `Attribute`, `OnEvent`, `StyleSheet`, `Lifetime` |
| Numeric key | Treated as an implicit child (`Children`) |

```luau
Seam.New("TextButton", {
	-- Plain assignment
	Text = "Click",

	-- State binding
	BackgroundColor3 = Seam.Spring(HoverColor, 25, 1),

	-- Declaration
	[Seam.Attribute "Id"] = "Primary",
	[Seam.OnEvent "Activated"] = function()
		print("clicked")
	end,

	-- Implicit child
	Seam.New("UICorner", {
		CornerRadius = UDim.new(0, 8),
	}),
})
```

### Scoped usage

```luau
local MyScope = Seam.Scope(Seam)

local Gui = MyScope:New("ScreenGui", {
	Parent = PlayerGui,
})
```

Anything returned from `Scope:New` is registered on the scope for cleanup.

To make something reusable, like a button, write a function that takes a scope. See [Making a component](/docs/Tutorials/components).
