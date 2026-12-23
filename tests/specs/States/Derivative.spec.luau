local Derivative = Seam.Derivative
local Value = Seam.Value

local function wait(seconds)
	advance(seconds)
	step(0)
end

it("gives the rate of a number, and zero once it stops", function()
	local source = Value(0)
	local rate = Derivative(source)
	expect(rate:Get()).toBe(0)

	source:Set(10)
	wait(0.5)
	expect(rate:Get()).toBeCloseTo(20)

	source:Set(5)
	wait(0.25)
	expect(rate:Get()).toBeCloseTo(-20)

	wait(0.1)
	expect(rate:Get()).toBe(0)

	-- Time spent resting does not count
	wait(10)
	source:Set(15)
	wait(0.5)
	expect(rate:Get()).toBeCloseTo(20)
	rate:Destroy()
end)

it("never divides by nothing when a change lands right before a frame", function()
	local source = Value(0)
	local rate = Derivative(source)

	source:Set(1)
	step(0)
	expect(rate:Get()).toBeCloseTo(60)

	source:Set(2)
	step(0)
	expect(rate:Get()).toBeCloseTo(60)
	rate:Destroy()
end)

it("matches a spring's own velocity, whichever steps first", function()
	local first = Seam.Spring(0, 8, 0.7)
	local before = Derivative(first)
	first:SetTarget(100)
	local after = Derivative(first)

	for _ = 1, 60 do
		wait(0.001)
		-- One frame behind, and averaged over a frame
		if first:Get() > 1 then
			expect(math.abs(before:Get() - first:GetVelocity()) < 10).toBe(true)
			expect(before:Get()).toBeCloseTo(after:Get(), 3)
		end
	end

	expect(before:Get() > 100).toBe(true)
	before:Destroy()
	after:Destroy()
	first:Destroy()
end)

it("keeps the type when it can hold any rate", function()
	local cases = {
		{ Vector2.new(1, 2), Vector2.new(2, 0), Vector2.new(2, -4) },
		{ Vector3.new(1, 2, 3), Vector3.new(2, 0, 3), Vector3.new(2, -4, 0) },
		{ UDim.new(1, 10), UDim.new(0, 10), UDim.new(-2, 0) },
		{ UDim2.new(0, 10, 1, 0), UDim2.new(1, 10, 0, 0), UDim2.new(2, 0, -2, 0) },
		{ Color3.new(1, 0, 0), Color3.new(0, 0.5, 0), Color3.new(-2, 1, 0) },
	}

	for _, case in cases do
		local source = Value(case[1])
		local rate = Derivative(source)

		source:Set(case[2])
		wait(0.5)
		expect(rate:Get()).toBe(case[3])
		rate:Destroy()
	end
end)

it("gives a CFrame's velocity and turn per second", function()
	local source = Value(CFrame.new(0, 0, 0))
	local rate = Derivative(source)
	expect(rate:Get()).toBe(CFrame.new())

	source:Set(CFrame.new(1, 2, 3) * CFrame.Angles(0, math.rad(30), 0))
	wait(0.5)

	local expected = CFrame.Angles(0, math.rad(60), 0)
	expect(rate:Get().Position).toBe(Vector3.new(2, 4, 6))
	expect((rate:Get().LookVector - expected.LookVector).Magnitude < 0.001).toBe(true)
	rate:Destroy()
end)

it("gives a list of numbers for a type that can't hold every rate, and nil when there is no rate", function()
	local range = Value(NumberRange.new(5, 10))
	local rangeRate = Derivative(range)
	expect(rangeRate:Get()).toEqual({ 0, 0 })

	range:Set(NumberRange.new(10, 11))
	wait(0.5)
	expect(rangeRate:Get()[1]).toBeCloseTo(10)
	expect(rangeRate:Get()[2]).toBeCloseTo(2)
	rangeRate:Destroy()

	for _, pair in { { "a", "b" }, { true, false }, { { 1 }, { 2 } } } do
		local source = Value(pair[1] :: any)
		local rate = Derivative(source)
		source:Set(pair[2] :: any)
		wait(0.5)
		expect(rate:Get()).toBeNil()
		rate:Destroy()
	end
end)

it("has no rate while its source goes from nil to a value", function()
	local source = Value(nil :: any)
	local rate = Derivative(source)

	source:Set(5)
	wait(0.5)
	expect(rate:Get()).toBeNil()
	source:Set(10)
	wait(0.5)
	expect(rate:Get()).toBeCloseTo(10)
	rate:Destroy()
end)

it("gives UDim offsets in pixels per second", function()
	local source = Value(UDim.new(0, 0))
	local rate = Derivative(source)

	source:Set(UDim.new(0, 100))
	wait(0.501)
	expect(rate:Get()).toBe(UDim.new(0, 199))
	rate:Destroy()
end)

it("follows a part however it moves, until either is destroyed", function()
	local part = Instance.new("Part")
	part.Position = Vector3.new(0, 0, 0)
	local velocity = Derivative(part)
	expect(velocity:Get()).toBe(Vector3.new(0, 0, 0))

	part.Position = Vector3.new(0, 5, 0)
	wait(0.5)
	expect(velocity:Get()).toBe(Vector3.new(0, 10, 0))
	wait(0.5)
	expect(velocity:Get()).toBe(Vector3.new(0, 0, 0))

	part.Position = Vector3.new(0, 0, 0)
	wait(0.5)
	expect(velocity:Get()).toBe(Vector3.new(0, -10, 0))
	destroyInstance(part)
	expect(velocity:Get()).toBe(Vector3.new(0, 0, 0))

	expect(function()
		Derivative(Instance.new("Folder"))
	end).toThrow("can't follow a Folder")
end)

it("stops when its scope is destroyed", function()
	local scope = Seam.Scope(Seam)
	local source = Value(0)
	local rate = scope:Derivative(source)

	source:Set(1)
	scope:Destroy()
	wait(1)
	expect(rate:Get()).toBe(0)
	expect(source.Dependents).toBeNil()
end)
