local ForPairs = Seam.ForPairs
local Value = Seam.Value

it("maps table entries and only recomputes keys that changed", function()
	local source = Value({ a = 1, b = 2 })
	local calls = {}
	local mapped = ForPairs(source, function(_use, index, value)
		calls[index] = (calls[index] or 0) + 1
		return value * 10
	end)

	expect(mapped:Get()).toEqual({ a = 10, b = 20 })
	expect(calls).toEqual({ a = 1, b = 1 })

	source:Set({ a = 1, b = 4, c = 3 })
	expect(mapped:Get()).toEqual({ a = 10, b = 40, c = 30 })
	expect(calls.a).toBe(1)
	expect(calls.b).toBe(2)
	expect(calls.c).toBe(1)

	source:Set({ a = 1 })
	expect(mapped:Get()).toEqual({ a = 10 })
	expect(calls.a).toBe(1)
end)

it("requires the tracked value to be a table", function()
	local source = Value(1)
	local mapped = ForPairs(source, function()
		return nil
	end)

	expect(function()
		return mapped:Get()
	end).toThrow("ForPairs needs a table value")
end)

it("gives each entry a scope that is destroyed when the entry is removed or rebuilt", function()
	local source = Value({ a = 1, b = 2 })
	local cleaned = {}
	local mapped = ForPairs(source, function(_use, index, value, entryScope)
		entryScope:AddObject(function()
			table.insert(cleaned, `{index}{value}`)
		end)

		return value
	end)

	mapped:Get()
	expect(cleaned).toEqual({})

	source:Set({ a = 1, b = 3 })
	mapped:Get()
	expect(cleaned).toEqual({ "b2" })

	source:Set({ b = 3 })
	mapped:Get()
	expect(cleaned).toEqual({ "b2", "a1" })

	mapped:Destroy()
	expect(cleaned).toEqual({ "b2", "a1", "b3" })
end)

it("keeps an entry when isEqual says the new value matches", function()
	local source = Value({ sword = { Count = 1 } })
	local calls = 0
	local mapped = ForPairs(source, function(_use, _index, item)
		calls += 1
		return item.Count
	end, function(oldItem, newItem)
		return oldItem.Count == newItem.Count
	end)

	expect(mapped:Get()).toEqual({ sword = 1 })

	source:Set({ sword = { Count = 1 } }) -- A new table, but equal
	expect(mapped:Get()).toEqual({ sword = 1 })
	expect(calls).toBe(1)

	source:Set({ sword = { Count = 2 } })
	expect(mapped:Get()).toEqual({ sword = 2 })
	expect(calls).toBe(2)
end)

it("passes its scope to entries when made through a scope", function()
	local scope = Seam.Scope(Seam)
	local source = Value({ a = 1 })
	local cleaned = 0
	local mapped = scope:ForPairs(source, function(_use, _index, value, entryScope)
		entryScope:AddObject(function()
			cleaned += 1
		end)

		return entryScope:Value(value)
	end)

	expect(mapped:Get().a:Get()).toBe(1)

	scope:Destroy()
	expect(cleaned).toBe(1)
	expect(takeWarns()).toEqual({})
end)
