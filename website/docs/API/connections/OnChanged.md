---
sidebar_position: 1
---

# OnChanged
Connects to instance property changes, and to value changes on Seam states.

|Type|Since|Scoped|
|----|-----|------|
|Connection|0.0.1|Yes|

## Constructors
Embedded in `Seam.New`:

```luau
[Seam.OnChanged] = (PropertyName : string, NewValue : any) -> ()
```

Standalone:

```luau
Seam.OnChanged(Object : Instance | State, Callback : (PropertyName : string, NewValue : any) -> ()) -> RBXScriptConnection | Connection
```

## Usage
Instances go through `Instance.Changed` and return an `RBXScriptConnection`. Seam states go through the graph: the callback receives `"Value"` and the result of `:Get()`, and you get back a Seam connection with `Connected` and `Disconnect()`.

```luau
Seam.New("Frame", {
	[Seam.OnChanged] = function(PropertyName, NewValue)
		print(PropertyName, NewValue)
	end,
})
```

Standalone on a state:

```luau
local MyValue = Seam.Value(0)

local Connection = Seam.OnChanged(MyValue, function(PropertyName, NewValue)
	print(PropertyName, NewValue) -- "Value", 1
end)

MyValue:Set(1)
Connection:Disconnect()
```

For instances, this is equivalent to `Instance.Changed` with the new property value passed as the second argument.
