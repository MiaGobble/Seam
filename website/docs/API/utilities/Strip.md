---
sidebar_position: 7
---

# Strip
Returns a copy of a dictionary without the listed properties.

|Type|Since|Scoped|
|----|-----|------|
|Utility|2.0.0|No|

## Constructor
```luau
Seam.Strip(Target : {[string] : any}, StrippedProps : {string}) -> {[string] : any}
```

## Usage
```luau
local Properties = {
	Text = "Play",
	OnClick = StartGame,
}

local Stripped = Seam.Strip(Properties, {"OnClick"})
-- Stripped == {Text = "Play"}
-- Properties still has OnClick
```

`Target` is never changed. The copy is shallow, so nested tables are shared with `Target`. Names in `StrippedProps` that aren't in `Target` are ignored.

It's handy in components, where you want to pass the caller's properties on to `Scope:New` but some of them are only meant for the component:

```luau
local function Button(Scope, Properties)
	local ButtonProperties = Seam.Strip(Properties, {"OnClick"})

	ButtonProperties[Seam.OnEvent "Activated"] = Properties.OnClick

	return Scope:New("TextButton", ButtonProperties)
end
```
