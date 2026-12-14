return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam

	local SetValue = Seam.SetValue
	local Value = Seam.Value

	describe("SetValue", function()
		it("returns the new value when the state is nil", function()
			expect(SetValue(nil, 5)).toBe(5)
		end)

		it("writes states through their Set method", function()
			local state = Value(1)
			expect(SetValue(state, 8)).toBe(8)
			expect(state:Get()).toBe(8)
			state:Destroy()
		end)

		it("leaves non-state values unchanged", function()
			expect(SetValue(3, 4)).toBe(4)
			expect(SetValue("keep", "next")).toBe("next")
		end)

		it("writes a state whose current value is nil", function()
			local state = Value(nil)
			SetValue(state, 3)
			expect(state:Get()).toBe(3)
			state:Destroy()
		end)

		it("leaves states without a Set method unchanged", function()
			local source = Value(2)
			local doubled = Seam.Computed(function(use)
				return use(source) * 2
			end)

			expect(SetValue(doubled, 9)).toBe(9)
			expect(doubled:Get()).toBe(4)
			doubled:Destroy()
			source:Destroy()
		end)
	end)
end
