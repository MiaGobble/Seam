return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam

	local Value = Seam.Value
	local Computed = Seam.Computed
	local OnChanged = Seam.OnChanged

	describe("Computed", function()
		it("computes from dependencies and updates when they change", function()
			local width = Value(2)
			local height = Value(3)
			local area = Computed(function(use)
				return use(width) * use(height)
			end)

			expect(area.Value).toBe(6)

			width.Value = 4
			expect(area.Value).toBe(12)

			local fires = 0
			OnChanged(area, function()
				fires += 1
			end)
			height.Value = 5
			expect(area.Value).toBe(20)
			expect(fires).toBe(1)

			area:Destroy()
			width:Destroy()
			height:Destroy()
		end)

		it("reads the latest dependency value on first use", function()
			local value = Value(1)
			local doubled = Computed(function(use)
				return use(value) * 2
			end)

			value.Value = 4
			expect(doubled.Value).toBe(8)

			doubled:Destroy()
			value:Destroy()
		end)

		it("propagates through nested computations", function()
			local value = Value(2)
			local plusOne = Computed(function(use)
				return use(value) + 1
			end)
			local doubled = Computed(function(use)
				return use(plusOne) * 2
			end)

			expect(doubled.Value).toBe(6)
			value.Value = 4
			expect(doubled.Value).toBe(10)

			doubled:Destroy()
			plusOne:Destroy()
			value:Destroy()
		end)

		it("drops dependencies that are no longer used", function()
			local choice = Value(true)
			local first = Value(1)
			local second = Value(10)
			local selected = Computed(function(use)
				if use(choice) then
					return use(first)
				end

				return use(second)
			end)

			expect(selected.Value).toBe(1)
			choice.Value = false
			expect(selected.Value).toBe(10)

			first.Value = 5
			expect(selected.Value).toBe(10)

			second.Value = 7
			expect(selected.Value).toBe(7)

			selected:Destroy()
			choice:Destroy()
			first:Destroy()
			second:Destroy()
		end)

		it("passes plain values through use without tracking them", function()
			local computed = Computed(function(use)
				return use(5) + use("ok"):len()
			end)

			expect(computed.Value).toBe(7)
			computed:Destroy()
		end)

		it("does not re-enter while a computation is running", function()
			local value = Value(1)
			local computed = Computed(function(use)
				if use(value) == 1 then
					value.Value = 2
				end

				return use(value)
			end)

			expect(computed.Value).toBe(2)
			computed:Destroy()
			value:Destroy()
		end)

		it("evaluates a shared computed once when both parents change", function()
			local source = Value(1)
			local left = Computed(function(use)
				return use(source) + 1
			end)
			local right = Computed(function(use)
				return use(source) + 1
			end)
			local runs = 0
			local total = Computed(function(use)
				runs += 1
				return use(left) + use(right)
			end)

			expect(total.Value).toBe(4)
			runs = 0
			source.Value = 2
			expect(total.Value).toBe(6)
			expect(runs).toBe(1)

			total:Destroy()
			right:Destroy()
			left:Destroy()
			source:Destroy()
		end)

		it("tracks a source once when the callback reads it twice", function()
			local source = Value(1)
			local runs = 0
			local summed = Computed(function(use)
				runs += 1
				return use(source) + use(source)
			end)

			expect(summed.Value).toBe(2)
			runs = 0
			source.Value = 2
			expect(summed.Value).toBe(4)
			expect(runs).toBe(1)

			summed:Destroy()
			source:Destroy()
		end)

		it("does not recompute an unread computed until it is read", function()
			local source = Value(1)
			local runs = 0
			local doubled = Computed(function(use)
				runs += 1
				return use(source) * 2
			end)

			expect(doubled.Value).toBe(2)
			runs = 0
			source.Value = 3
			expect(runs).toBe(0)
			expect(doubled.Value).toBe(6)
			expect(runs).toBe(1)

			doubled:Destroy()
			source:Destroy()
		end)

		it("notifies a listener without a later read", function()
			local source = Value(1)
			local doubled = Computed(function(use)
				return use(source) * 2
			end)

			expect(doubled.Value).toBe(2)

			local fires = 0
			OnChanged(doubled, function()
				fires += 1
			end)
			source.Value = 3
			expect(fires).toBe(1)
			expect(doubled.Value).toBe(6)

			doubled:Destroy()
			source:Destroy()
		end)

		it("stops propagation when a computed value stays the same", function()
			local source = Value(1)
			local stable = Computed(function(use)
				use(source)
				return 1
			end)
			local runs = 0
			local child = Computed(function(use)
				runs += 1
				return use(stable)
			end)

			expect(child.Value).toBe(1)
			runs = 0
			source.Value = 2
			expect(child.Value).toBe(1)
			expect(runs).toBe(0)

			child:Destroy()
			stable:Destroy()
			source:Destroy()
		end)

		it("updates a long chain", function()
			local root = Value(0)
			local tail = root

			for _ = 1, 1500 do
				local previous = tail
				tail = Computed(function(use)
					return use(previous) + 1
				end)
				expect(tail.Value).toBe(previous.Value + 1)
			end

			root.Value = 1
			expect(tail.Value).toBe(1501)

			tail:Destroy()
			root:Destroy()
		end)

		it("runs each computed once when a cold chain crosses a segment", function()
			local root = Value(0)
			local tail = root
			local runs = {}

			for index = 1, 130 do
				local previous = tail
				local step = index

				tail = Computed(function(use)
					runs[step] = (runs[step] or 0) + 1
					return use(previous) + 1
				end)
			end

			expect(tail.Value).toBe(130)

			for index = 1, 130 do
				expect(runs[index]).toBe(1)
			end

			tail:Destroy()
			root:Destroy()
		end)

		it("reads a deep chain from the tail", function()
			local root = Value(0)
			local tail = root

			for _ = 1, 500 do
				local previous = tail
				tail = Computed(function(use)
					return use(previous) + 1
				end)
			end

			expect(tail.Value).toBe(500)
			root.Value = 1
			expect(tail.Value).toBe(501)

			tail:Destroy()
			root:Destroy()
		end)
	end)
end
