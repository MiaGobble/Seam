---
sidebar_position: 16
---

# Resource
A reactive state for asynchronously loaded values with an explicit load status.

|Type|Since|Scoped|
|----|-----|------|
|State|1.0.0|Yes|

## Constructor
```luau
Seam.Resource(Callback : () -> T) -> Resource
```

Starts loading immediately on construction.

## Methods
#### `Get() -> any`
The loaded value.

#### `Set(NewValue : any)`
Writes the loaded value, sets the status to `"Ready"`, and clears the error.

#### `GetStatus() -> "Idle" | "Loading" | "Ready" | "Error"`
#### `SetStatus(NewStatus : "Idle" | "Loading" | "Ready" | "Error")`
Current load status.

#### `GetError() -> any`
#### `SetError(NewError : any)`
Error from the last failed callback, if any.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time `Seam.New` applies this state to an instance property. Reading the state does not count. Disconnect the returned connection to stop.

#### `Refresh()`
Starts a new load. Increments an internal request id so stale async completions are ignored.

#### `Destroy()`
Cleans up the resource.

## Usage
```luau
local Profile = Seam.Resource(function()
	return ReplicatedStorage.GetProfile:InvokeServer()
end)

print(Profile:GetStatus()) -- "Loading"

Seam.OnChanged(Profile, function()
	if Profile:GetStatus() == "Ready" then
		print(Profile:Get())
	elseif Profile:GetStatus() == "Error" then
		warn(Profile:GetError())
	end
end)

task.delay(5, function()
	Profile:Refresh()
end)
```

Flow: construct → `"Loading"` → `"Ready"` or `"Error"`. The constructor starts the first load, so `"Idle"` is never seen from outside.
