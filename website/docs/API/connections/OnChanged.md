---
sidebar_position: 1
---

# OnChanged
Connects to instance property changes, and to value changes on Seam states.

|Type|Since|Scoped|
|----|-----|------|
|Connection|0.0.1|Yes|

## Constructors
Embedded in `New`:

```lua
[OnChanged] = (PropertyName : string, NewValue : any) -> ()
```

Standalone:

```lua
OnChanged(Object : Instance | State, Callback : (PropertyName : string, NewValue : any) -> ()) -> RBXScriptConnection
```

## Usage
Instances go through `Instance.Changed`. Seam states go through the graph: the callback receives `"Value"` and the result of `:Get()`.

```lua
New("Frame", {
	[OnChanged] = function(PropertyName, NewValue)
		print(PropertyName, NewValue)
	end,
})
```

Standalone on a state:

```lua
local MyValue = Value(0)

local Connection = OnChanged(MyValue, function(PropertyName, NewValue)
	print(PropertyName, NewValue) -- "Value", 1
end)

MyValue:Set(1)
Connection:Disconnect()
```

For instances, this is equivalent to `Instance.Changed` with the new property value passed as the second argument.
