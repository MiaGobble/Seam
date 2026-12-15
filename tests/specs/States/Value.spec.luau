return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam

	local Value = Seam.Value
	local OnChanged = Seam.OnChanged

	describe("Value", function()
		it("stores the initial value and notifies listeners when it changes", function()
			local state = Value(1)
			local propertyName = nil
			local newValue = nil
			local fires = 0

			OnChanged(state, function(property, value)
				fires += 1
				propertyName = property
				newValue = value
			end)

			expect(state:Get()).toBe(1)
			state:Set(1)
			expect(fires).toBe(0)

			state:Set(4)
			expect(state:Get()).toBe(4)
			expect(fires).toBe(1)
			expect(propertyName).toBe("Value")
			expect(newValue).toBe(4)

			state:Set(nil)
			expect(state:Get()).toBeNil()
			state:Destroy()
		end)

		it("rejects a value of a different type", function()
			local state = Value(1)

			expect(function()
				state:Set("nope")
			end).toThrow("Invalid value type!")

			expect(state:Get()).toBe(1)
			state:Destroy()
		end)

		it("learns a type from the first non-nil assignment", function()
			local state = Value(nil)
			state:Set("ready")
			expect(state:Get()).toBe("ready")

			expect(function()
				state:Set(1)
			end).toThrow("Invalid value type!")

			state:Destroy()
		end)

		it("clones table values and updates them immutably", function()
			local original = {
				counts = { a = 1 },
				items = { "red" },
			}
			local state = Value(original)

			original.counts.a = 9
			expect(state:Get().counts.a).toBe(9)

			local beforeInsert = state:Get()
			state:TableInsert("blue", { "items" })
			expect(#beforeInsert.items).toBe(1)
			expect(state:Get().items[2]).toBe("blue")

			local beforeSet = state:Get()
			state:TableSet(2, { "counts", "a" })
			expect(beforeSet.counts.a).toBe(9)
			expect(state:Get().counts.a).toBe(2)

			local beforeRemove = state:Get()
			state:TableRemove(1, { "items" })
			expect(beforeRemove.items[1]).toBe("red")
			expect(state:Get().items[1]).toBe("blue")

			state:TableSet({ reset = true })
			expect(state:Get().reset).toBe(true)
			state:Destroy()
		end)

		it("rejects table edits that do not point at a table", function()
			local state = Value(1)
			expect(function()
				state:TableInsert("x")
			end).toThrow("can only be used when Value is a table")

			local tableState = Value({ a = 1 })
			expect(function()
				tableState:TableSet(2, "a")
			end).toThrow("Path must be a table of keys")
			expect(function()
				tableState:TableSet(2, { "missing", "child" })
			end).toThrow("Path points to a non-table value")
			expect(function()
				tableState:TableRemove("first")
			end).toThrow("RemovedValueIndex must be a number")

			state:Destroy()
			tableState:Destroy()
		end)

		it("rejects writes after it is locked and still allows reads", function()
			local state = Value("open")
			state:Lock()

			expect(state:Get()).toBe("open")
			expect(function()
				state:Set("closed")
			end).toThrow("Attempt to modify value when locked.")
			expect(state:Get()).toBe("open")
		end)
	end)
end
