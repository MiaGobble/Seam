---
sidebar_position: 4
---

# Array summation
This is a simple example where we have a `Computed` represent a total value between a table of numbers. This state changes whenever the table changes!

It looks like this:

```luau
local Scope = Seam.Scope(Seam)

local Array = Scope:Value({})

local TotalValue = Scope:Computed(function(Use)
	local Total = 0
	
	for _, Value : number in Use(Array) do
		Total += Value
	end
	
	return Total
end)

print(TotalValue:Get()) -- 0

Array:Set({1, 2, 3})

print(TotalValue:Get()) -- 6

Array:Set({5, 5})

print(TotalValue:Get()) -- 10

Array:Set({2.5, 3.5, 7, 11})

print(TotalValue:Get()) -- 25
```