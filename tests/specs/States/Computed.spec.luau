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

			expect(area:Get()).toBe(6)

			width:Set(4)
			expect(area:Get()).toBe(12)

			local fires = 0
			OnChanged(area, function()
				fires += 1
			end)
			height:Set(5)
			expect(area:Get()).toBe(20)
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

			value:Set(4)
			expect(doubled:Get()).toBe(8)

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

			expect(doubled:Get()).toBe(6)
			value:Set(4)
			expect(doubled:Get()).toBe(10)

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

			expect(selected:Get()).toBe(1)
			choice:Set(false)
			expect(selected:Get()).toBe(10)

			first:Set(5)
			expect(selected:Get()).toBe(10)

			second:Set(7)
			expect(selected:Get()).toBe(7)

			selected:Destroy()
			choice:Destroy()
			first:Destroy()
			second:Destroy()
		end)

		it("passes plain values through use without tracking them", function()
			local computed = Computed(function(use)
				return use(5) + use("ok"):len()
			end)

			expect(computed:Get()).toBe(7)
			computed:Destroy()
		end)

		it("does not re-enter while a computation is running", function()
			local value = Value(1)
			local computed = Computed(function(use)
				if use(value) == 1 then
					value:Set(2)
				end

				return use(value)
			end)

			expect(computed:Get()).toBe(2)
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

			expect(total:Get()).toBe(4)
			runs = 0
			source:Set(2)
			expect(total:Get()).toBe(6)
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

			expect(summed:Get()).toBe(2)
			runs = 0
			source:Set(2)
			expect(summed:Get()).toBe(4)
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

			expect(doubled:Get()).toBe(2)
			runs = 0
			source:Set(3)
			expect(runs).toBe(0)
			expect(doubled:Get()).toBe(6)
			expect(runs).toBe(1)

			doubled:Destroy()
			source:Destroy()
		end)

		it("notifies a listener without a later read", function()
			local source = Value(1)
			local doubled = Computed(function(use)
				return use(source) * 2
			end)

			expect(doubled:Get()).toBe(2)

			local fires = 0
			OnChanged(doubled, function()
				fires += 1
			end)
			source:Set(3)
			expect(fires).toBe(1)
			expect(doubled:Get()).toBe(6)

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

			expect(child:Get()).toBe(1)
			runs = 0
			source:Set(2)
			expect(child:Get()).toBe(1)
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
				expect(tail:Get()).toBe(previous:Get() + 1)
			end

			root:Set(1)
			expect(tail:Get()).toBe(1501)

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

			expect(tail:Get()).toBe(130)

			for index = 1, 130 do
				expect(runs[index]).toBe(1)
			end

			tail:Destroy()
			root:Destroy()
		end)

		it("tracks several sources that are first read in the same run", function()
			local readAll = Value(false)
			local sources = {}

			for index = 1, 16 do
				sources[index] = Value(index)
			end

			local total = Computed(function(use)
				local sum = 0

				if use(readAll) then
					for _, source in sources do
						sum += use(source)
					end
				end

				return sum
			end)

			local fires = 0
			OnChanged(total, function()
				fires += 1
			end)

			expect(total:Get()).toBe(0)
			readAll:Set(true)
			expect(total:Get()).toBe(136)

			for _, source in sources do
				source:Set(source:Get() + 1)
			end

			expect(total:Get()).toBe(152)
			expect(fires).toBe(17)

			total:Destroy()
			readAll:Destroy()

			for _, source in sources do
				source:Destroy()
			end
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

			expect(tail:Get()).toBe(500)
			root:Set(1)
			expect(tail:Get()).toBe(501)

			tail:Destroy()
			root:Destroy()
		end)
	end)
end
