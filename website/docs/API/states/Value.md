---
sidebar_position: 1
---

# Value
A core state representing a single mutable value.

|Type|Since|Scoped|
|----|-----|------|
|State|0.0.1|Yes|

## Constructor
```luau
Seam.Value(InitialValue : any) -> Value
```

Tables passed in are cloned before storage, unless [`CloneTableValues`](/docs/API/utilities/Configure#clonetablevalues-boolean) is turned off.

## Methods
#### `Get() -> any`
Returns the current value.

#### `Set(NewValue : any)`
Writes a new value. After the first non-nil write, the value's type is locked; a different type errors. Turn that off with [`IgnoreValueType`](/docs/API/utilities/Configure#ignorevaluetype-boolean). A write that does not change the value does not notify listeners.

#### `OnAttached(Callback : (AttachedInstance : Instance) -> ()) -> Connection`
Runs `Callback` each time this state is bound to an instance property through `Seam.New` or `:Bind`. Reading the state does not count. Disconnect the returned connection to stop.

#### `TableSet(NewTargetValue : any, Path : {any}?)`
Replaces a nested table entry by cloning the path to that entry, then assigning. An empty or omitted path replaces the entire value, same as `Set`.

#### `TableInsert(InsertedValue : any, Path : {any}?)`
Inserts into a nested table after cloning the path.

#### `TableRemove(Index : number, Path : {any}?)`
Removes an array index from a nested table after cloning the path.

#### `Lock()`
Permanently freezes the value. Later `Set` calls error, reads still work. Also destroys the value's bindings. Locking is irreversible.

#### `Destroy()`
Cleans up the value and its bindings.

## Usage
```luau
local MyValue = Seam.Value(0)
print(MyValue:Get()) -- 0

MyValue:Set(1) -- Notifies listeners
```

Pass a `Seam.Value` into animation states so updates retarget automatically:

```luau
local Goal = Seam.Value(0)
local Motion = Seam.Spring(Goal, 20, 1)

Goal:Set(1) -- Spring retargets
```

Use table helpers for immutable nested updates:

```luau
local Inventory = Seam.Value({
	Weapons = {"Sword"},
})

Inventory:TableInsert("Shield", {"Weapons"})
print(Inventory:Get().Weapons[2]) -- "Shield"

Inventory:TableSet("Bow", {"Weapons", 1})
Inventory:TableRemove(2, {"Weapons"})
```

When bound through `Seam.New`, table values are cloned onto the instance so consumers do not share the internal table reference.

`MyValue:Lock()` permanently freezes writes and destroys the reactive backend for that value.
