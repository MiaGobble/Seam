return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam
	local Enum = context.roblox.Enum

	local Tween = Seam.Tween
	local Value = Seam.Value
	local OnChanged = Seam.OnChanged

	local function linear(time)
		return {
			Time = time,
			EasingStyle = Enum.EasingStyle.Linear,
			EasingDirection = Enum.EasingDirection.Out,
		}
	end

	describe("Tween", function()
		it("interpolates toward the target over the tween duration", function()
			local tween = Tween(0, linear(1))
			expect(tween:Get()).toBe(0)
			expect(tween:GetTweenInfo().Time).toBe(1)

			tween:SetTarget(10)
			context.advance(0.25)
			context.step(0)
			expect(tween:Get()).toBeCloseTo(2.5)

			local fires = 0
			OnChanged(tween, function()
				fires += 1
			end)

			context.advance(0.75)
			context.step(0)
			expect(tween:Get()).toBeCloseTo(10)
			expect(fires).toBe(1)

			context.step(0)
			expect(fires).toBe(1)
			tween:Destroy()
		end)

		it("reads tween info from a state and can snap the current value", function()
			local info = Value(linear(1))
			local tween = Tween(0, info)
			tween:SetTarget(10)

			context.advance(0.25)
			context.step(0)
			expect(tween:Get()).toBeCloseTo(2.5)

			info:Set(linear(0.25))
			context.step(0)
			expect(tween:Get()).toBeCloseTo(10)

			tween:Set(4)
			context.step(0)
			expect(tween:Get()).toBeCloseTo(4)
			tween:Destroy()
			info:Destroy()
		end)

		it("follows a state used as the goal", function()
			local goal = Value(0)
			local tween = Tween(goal, linear(1))

			goal:Set(8)
			context.step(0)
			context.advance(1)
			context.step(0)
			expect(tween:Get()).toBeCloseTo(8)

			tween:Destroy()
			goal:Destroy()
		end)

		it("sleeps until its target changes and ignores a target it already has", function()
			local reads = 0
			local info = setmetatable({}, {
				__index = function(_, key)
					if key == "Time" then
						reads += 1
						return 1
					elseif key == "EasingStyle" then
						return Enum.EasingStyle.Linear
					elseif key == "EasingDirection" then
						return Enum.EasingDirection.Out
					end

					return nil
				end,
			})
			local goal = Value(0)
			local tween = Tween(goal, info)

			context.step(0)
			tween:SetTarget(0)
			context.step(0)
			expect(reads).toBe(0)

			goal:Set(10)
			context.advance(1)
			context.step(0)
			expect(tween:Get()).toBeCloseTo(10)

			local settledReads = reads
			context.step(0)
			expect(reads).toBe(settledReads)

			tween:Destroy()
			goal:Destroy()
		end)

		it("snaps at once when the duration is zero", function()
			local tween = Tween(0, linear(0))
			tween:SetTarget(5)
			expect(tween:Get()).toBe(5)
			tween:Destroy()
		end)

		it("snaps values that cannot be interpolated", function()
			local tween = Tween("Closed", linear(1))
			tween:SetTarget("Open")
			expect(tween:Get()).toBe("Open")
			context.step(0)
			expect(tween:Get()).toBe("Open")
			tween:Destroy()
		end)
	end)
end
