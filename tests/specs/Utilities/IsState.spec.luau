local IsState = Seam.IsState
local Value = Seam.Value

it("returns false for anything that is not a Seam state", function()
	expect(IsState(nil)).toBe(false)
	expect(IsState(1)).toBe(false)
	expect(IsState("state")).toBe(false)
	expect(IsState({})).toBe(false)
	expect(IsState({ Value = 1 })).toBe(false)
end)

it("returns true for Seam state objects", function()
	local value = Value(1)

	local states = {
		value,
		Seam.Computed(function(use)
			return use(value) + 1
		end),
		Seam.Resource(function()
			return 1
		end),
		Seam.Bezier(0, 0, 1, 2),
		Seam.Spring(0, 1, 1),
		Seam.Tween(0, { Time = 1 }),
		Seam.Rendered(function()
			return 0
		end),
		Seam.ForPairs(Value({ a = 1 }), function(_use, _index, item)
			return item
		end),
	}

	for _, state in states do
		expect(IsState(state)).toBe(true)
	end
end)
