---
sidebar_position: 6
---

# Batch
Holds state updates back until a group of changes is done.

|Type|Since|Scoped|
|----|-----|------|
|Utility|1.0.0|No|

## Callable Form
```luau
Seam.Batch(Callback : (...any) -> ...any, ...any) -> ...any
```

Wraps `Begin` / `End` around the callback. Errors are re-raised after the batch ends.

With [`AllowBatching`](/docs/API/utilities/Configure#allowbatching-boolean) turned off, batches still run their callback but hold nothing back.

With [`DeferUpdates`](/docs/API/utilities/Configure#deferupdates-boolean) turned on, updates are already grouped, so you rarely need a batch. Held updates then run after the current code finishes, not when the batch ends.

## Methods
#### `Begin()`
Starts (or nests) a batch transaction.

#### `End()`
Ends the current transaction. When the outermost batch closes, the held updates run. Calling `End` without a matching `Begin` errors.

## Usage
While a batch is open, state changes are held back. Computeds, effects, `OnChanged` callbacks, and properties driven by states update once, when the outermost batch ends, and see the final values. Reading a state inside the batch still gives its latest value. Nested batches are supported.

```luau
Seam.Batch(function()
	MyValue1:Set(10)
	MyValue2:Set(20)
end)
```

Or manually:

```luau
Seam.Batch.Begin()
MyValue1:Set(10)
MyValue2:Set(20)
Seam.Batch.End()
```

Use `Batch` when updating many dependent states at once to avoid intermediate recomputes.
