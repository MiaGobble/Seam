local GetValue = Seam.GetValue
local Value = Seam.Value
local Computed = Seam.Computed

it("returns nil for nil input", function()
	expect(GetValue(nil)).toBeNil()
end)

it("returns plain values unchanged", function()
	expect(GetValue(42)).toBe(42)
	expect(GetValue("hello")).toBe("hello")
	expect(GetValue(false)).toBe(false)

	local plain = { answer = 7 }
	expect(GetValue(plain)).toBe(plain)
end)

it("returns the current value from a Value state", function()
	local state = Value(10)
	expect(GetValue(state)).toBe(10)

	state:Set(20)
	expect(GetValue(state)).toBe(20)
end)

it("reads through Computed states", function()
	local value = Value(3)
	local computed = Computed(function(use)
		return use(value) * 2
	end)

	expect(GetValue(computed)).toBe(6)
end)
