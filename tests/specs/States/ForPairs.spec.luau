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
