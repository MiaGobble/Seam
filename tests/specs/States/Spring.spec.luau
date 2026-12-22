local Spring = Seam.Spring
local Value = Seam.Value
local OnChanged = Seam.OnChanged

it("starts at the initial value and moves toward a new target", function()
	local spring = Spring(0, 10, 1)
	expect(spring:Get()).toBe(0)
	expect(spring:GetVelocity()).toBeCloseTo(0)
	expect(spring:GetSpeed()).toBe(10)
	expect(spring:GetDampening()).toBe(1)

	step(0)
	spring:SetTarget(10)
	advance(0.2)
	step(0.2)

	expect(spring:Get() > 0).toBe(true)
	expect(spring:Get() < 10).toBe(true)

	local fires = 0
	OnChanged(spring, function(propertyName)
		fires += 1
		expect(propertyName).toBe("Value")
	end)

	advance(5)
	step(0)
	expect(spring:Get()).toBeCloseTo(10)
	expect(fires).toBe(1)

	step(0)
	expect(fires).toBe(1)
	expect(spring:Get()).toBeCloseTo(10)

	spring:SetTarget(0)
	advance(5)
	step(0)
	expect(spring:Get()).toBeCloseTo(0)
end)

it("reads speed and dampening from states and animates vectors", function()
	local speed = Value(12)
	local dampening = Value(1)
	local spring = Spring(Vector3.new(0, 0, 0), speed, dampening)

	spring:SetTarget(Vector3.new(10, 0, 0))
	spring:SetSpeed(speed)
	spring:SetDampening(dampening)
	advance(5)
	step(0)

	expect(spring:Get().X).toBeCloseTo(10)
	expect(spring:Get().Y).toBeCloseTo(0)
	expect(spring:Get().Z).toBeCloseTo(0)

	spring:Set(Vector3.new(2, 0, 0))
	step(0)
	expect(spring:Get().X).toBeCloseTo(2)
end)

it("follows a state used as the goal", function()
	local goal = Value(0)
	local spring = Spring(goal, 10, 1)

	goal:Set(10)
	step(0)
	advance(5)
	step(0)
	expect(spring:Get()).toBeCloseTo(10)
end)

it("sleeps until its target moves", function()
	local reads = 0
	local function getSpeed()
		reads += 1
		return 10
	end
	local speed = { __SEAM_STATE = true, Get = getSpeed }
	local spring = Spring(0, speed, 1)

	step(0)
	spring:SetTarget(0)
	step(0)
	expect(reads).toBe(0)

	spring:SetTarget(10)
	advance(5)
	step(0)
	expect(spring:Get()).toBeCloseTo(10)

	local settledReads = reads
	step(0)
	expect(reads).toBe(settledReads)
end)

it("stops following its source once destroyed", function()
	local goal = Value(0)
	local spring = Spring(goal, 10, 1)
	expect(#goal.Dependents).toBe(1)

	spring:Destroy()
	expect(goal.Dependents).toBeNil()

	goal:Set(10)
	expect(#takeErrors()).toBe(0)
end)
