return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam

	local Value = Seam.Value
	local Effect = Seam.Effect
	local Scope = Seam.Scope
	local IsState = Seam.IsState

	describe("Effect", function()
		it("runs immediately and again when a dependency changes", function()
			local health = Value(1)
			local seen = nil
			local runs = 0
			local effect = Effect(function(use)
				runs += 1
				seen = use(health)
			end)

			expect(runs).toBe(1)
			expect(seen).toBe(1)
			expect(IsState(effect)).toBe(false)

			health.Value = 4
			expect(runs).toBe(2)
			expect(seen).toBe(4)

			effect:Destroy()
			health:Destroy()
		end)

		it("drops a dependency that the callback no longer reads", function()
			local choice = Value(true)
			local first = Value(1)
			local second = Value(10)
			local seen = nil
			local runs = 0
			local effect = Effect(function(use)
				runs += 1

				if use(choice) then
					seen = use(first)
					return
				end

				seen = use(second)
			end)

			expect(seen).toBe(1)
			choice.Value = false
			expect(runs).toBe(2)
			expect(seen).toBe(10)

			first.Value = 5
			expect(runs).toBe(2)
			expect(seen).toBe(10)

			second.Value = 7
			expect(runs).toBe(3)
			expect(seen).toBe(7)

			effect:Destroy()
			choice:Destroy()
			first:Destroy()
			second:Destroy()
		end)

		it("stops running after destroy", function()
			local health = Value(1)
			local runs = 0
			local effect = Effect(function(use)
				runs += 1
				use(health)
			end)

			effect:Destroy()
			health.Value = 2
			expect(runs).toBe(1)

			health:Destroy()
		end)

		it("is destroyed with its scope", function()
			local health = Value(1)
			local runs = 0
			local scope = Scope({
				Effect = Effect,
			})

			scope:Effect(function(use)
				runs += 1
				use(health)
			end)

			expect(runs).toBe(1)
			scope:Destroy()
			health.Value = 2
			expect(runs).toBe(1)

			health:Destroy()
		end)
	end)
end
