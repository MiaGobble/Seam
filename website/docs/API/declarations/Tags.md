---
sidebar_position: 10
---

# Tags
Adds CollectionService tags to an instance.

|Type|Since|Scoped|
|----|-----|------|
|Declaration|0.3.1|No|

## Constructor
```luau
[Seam.Tags] = {string}
```

## Usage
```luau
Seam.New(Object, {
	[Seam.Tags] = {"X", "Y", "Z"},
})
```

Equivalent to calling `Instance:AddTag` for each string. The tags stay on the instance. Destroying a scope doesn't remove them.
