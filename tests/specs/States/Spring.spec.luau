return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam
	local Vector3 = context.roblox.Vector3

	local Spring = Seam.Spring
	local Value = Seam.Value
	local OnChanged = Seam.OnChanged

	describe("Spring", function()
		it("starts at the initial value and moves toward a new target", function()
			local spring = Spring(0, 10, 1)
			expect(spring:Get()).toBe(0)
			expect(spring:GetVelocity()).toBeCloseTo(0)
			expect(spring:GetSpeed()).toBe(10)
			expect(spring:GetDampening()).toBe(1)

			context.step(0)
			spring:SetTarget(10)
			context.advance(0.2)
			context.step(0.2)

			expect(spring:Get() > 0).toBe(true)
			expect(spring:Get() < 10).toBe(true)

			local fires = 0
			OnChanged(spring, function(propertyName)
				fires += 1
				expect(propertyName).toBe("Value")
			end)

			context.advance(5)
			context.step(0)
			expect(spring:Get()).toBeCloseTo(10)
			expect(fires).toBe(1)

			context.step(0)
			expect(fires).toBe(1)
			expect(spring:Get()).toBeCloseTo(10)

			spring:SetTarget(0)
			context.advance(5)
			context.step(0)
			expect(spring:Get()).toBeCloseTo(0)
			spring:Destroy()
		end)

		it("reads speed and dampening from states and animates vectors", function()
			local speed = Value(12)
			local dampening = Value(1)
			local spring = Spring(Vector3.new(0, 0, 0), speed, dampening)

			spring:SetTarget(Vector3.new(10, 0, 0))
			spring:SetSpeed(speed)
			spring:SetDampening(dampening)
			context.advance(5)
			context.step(0)

			expect(spring:Get().X).toBeCloseTo(10)
			expect(spring:Get().Y).toBeCloseTo(0)
			expect(spring:Get().Z).toBeCloseTo(0)

			spring:Set(Vector3.new(2, 0, 0))
			context.step(0)
			expect(spring:Get().X).toBeCloseTo(2)

			spring:Destroy()
			speed:Destroy()
			dampening:Destroy()
		end)

		it("follows a state used as the goal", function()
			local goal = Value(0)
			local spring = Spring(goal, 10, 1)

			goal:Set(10)
			context.step(0)
			context.advance(5)
			context.step(0)
			expect(spring:Get()).toBeCloseTo(10)

			spring:Destroy()
			goal:Destroy()
		end)

		it("sleeps until its target moves", function()
			local reads = 0
			local function getSpeed()
				reads += 1
				return 10
			end
			local speed = { __SEAM_STATE = true, Get = getSpeed }
			local spring = Spring(0, speed, 1)

			context.step(0)
			spring:SetTarget(0)
			context.step(0)
			expect(reads).toBe(0)

			spring:SetTarget(10)
			context.advance(5)
			context.step(0)
			expect(spring:Get()).toBeCloseTo(10)

			local settledReads = reads
			context.step(0)
			expect(reads).toBe(settledReads)

			spring:Destroy()
		end)
	end)
end
