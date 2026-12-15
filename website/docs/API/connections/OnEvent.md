---
sidebar_position: 2
---

# OnEvent
Connects to a named Roblox instance event.

|Type|Since|Scoped|
|----|-----|------|
|Connection|0.0.1|Yes|

## Constructor
```luau
Seam.OnEvent(EventName : string)

[Seam.OnEvent(EventName)] = (...any) -> ()
```

## Methods
#### `Destroy()`
Disconnects all active connections created by this declaration.

## Usage
```luau
Seam.New("ImageButton", {
	[Seam.OnEvent "Activated"] = function()
		print("clicked")
	end,

	[Seam.OnEvent "MouseEnter"] = function()
		print("enter")
	end,
})
```

Equivalent to `Instance[EventName]:Connect(Callback)`. Using the same event on the same instance again replaces the previous connection. Call `Destroy()` on the returned object to disconnect everything it owns.
