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

-- A spring partway to 100, with the position and velocity it had there
local function createMovingSpring(speed, dampening)
	local spring = Spring(0, speed, dampening)

	spring:SetTarget(100)
	advance(0.1)
	step(0)

	return spring, spring:Get(), spring:GetVelocity()
end

it("keeps its position and velocity when speed or dampening changes mid-motion", function()
	for _, change in { { "SetSpeed", 20 }, { "SetSpeed", 2 }, { "SetDampening", 0.3 }, { "SetDampening", 3 } } do
		local spring, position, velocity = createMovingSpring(10, 1)

		spring[change[1]](spring, change[2])
		step(0)
		expect(spring:Get()).toBeCloseTo(position)
		expect(spring:GetVelocity()).toBeCloseTo(velocity)

		advance(20)
		step(0)
		expect(spring:Get()).toBeCloseTo(100)
		spring:Destroy()
	end
end)

it("keeps its position and velocity when a speed or dampening state changes mid-motion", function()
	local speed = Value(10)
	local dampening = Value(1)
	local spring, position, velocity = createMovingSpring(speed, dampening)

	speed:Set(20)
	dampening:Set(0.5)
	step(0)
	expect(spring:Get()).toBeCloseTo(position)
	expect(spring:GetVelocity()).toBeCloseTo(velocity)

	advance(5)
	step(0)
	expect(spring:Get()).toBeCloseTo(100)
end)

it("moves at the new speed after a change", function()
	local changed = Spring(0, 10, 1)
	local unchanged = Spring(0, 10, 1)

	changed:SetTarget(100)
	unchanged:SetTarget(100)
	advance(0.1)
	step(0)

	changed:SetSpeed(40)
	advance(0.1)
	step(0)
	expect(changed:Get() > unchanged:Get()).toBe(true)
end)

it("holds in place at zero speed, then carries on", function()
	local spring, position = createMovingSpring(10, 1)

	spring:SetSpeed(0)
	advance(5)
	step(0)
	expect(spring:Get()).toBeCloseTo(position)

	spring:SetSpeed(10)
	step(0)
	expect(spring:Get()).toBeCloseTo(position)

	advance(5)
	step(0)
	expect(spring:Get()).toBeCloseTo(100)
end)

it("ignores speed and dampening changes once destroyed mid-motion", function()
	local spring = createMovingSpring(10, 1)

	spring:Destroy()
	spring:SetSpeed(20)
	spring:SetDampening(0.5)
	expect(spring:GetSpeed()).toBe(20)
end)

it("moves every part of a value along the same curve as a spring of its own", function()
	for _, dampening in { 0.4, 1, 2 } do
		local whole = Spring(Vector3.new(0, 5, -20), 12, dampening)
		local parts = { Spring(0, 12, dampening), Spring(5, 12, dampening), Spring(-20, 12, dampening) }

		local function expectSame()
			for index, axis in { "X", "Y", "Z" } do
				expect(math.abs(whole:Get()[axis] - parts[index]:Get()) < 0.001).toBe(true)
				expect(math.abs(whole:GetVelocity()[axis] - parts[index]:GetVelocity()) < 0.001).toBe(true)
			end
		end

		for _, target in { Vector3.new(10, -5, 40), Vector3.new(-30, 0, 8) } do
			whole:SetTarget(target)
			parts[1]:SetTarget(target.X)
			parts[2]:SetTarget(target.Y)
			parts[3]:SetTarget(target.Z)

			for _ = 1, 5 do
				advance(0.03)
				step(0)
				expectSame()
			end
		end
	end
end)

it("multiplies speed and dampening by a random amount within the change", function()
	local function getFirstStep(speed, dampening, speedChange, dampeningChange)
		local spring = Spring(0, speed, dampening)
		expect(spring:RandomizeSpeed(speedChange)).toBe(spring)
		expect(spring:RandomizeDampening(dampeningChange)).toBe(spring)
		expect(spring:GetSpeed()).toBe(speed)
		expect(spring:GetDampening()).toBe(dampening)

		spring:SetTarget(100)
		advance(0.05)
		step(0)

		local position = spring:Get()
		spring:Destroy()
		return position
	end

	local changes = {
		{ 0.5, 0, getFirstStep(5, 1, 0, 0), getFirstStep(15, 1, 0, 0) },
		{ 0, 0.5, getFirstStep(10, 1.5, 0, 0), getFirstStep(10, 0.5, 0, 0) },
	}

	for _, change in changes do
		local positions = {}

		for _ = 1, 20 do
			local position = getFirstStep(10, 1, change[1], change[2])
			expect(position >= change[3] - 0.001 and position <= change[4] + 0.001).toBe(true)
			table.insert(positions, position)
		end

		table.sort(positions)
		expect(positions[20] - positions[1] > 0.01).toBe(true)
	end
end)
