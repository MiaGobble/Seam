local Hold = Seam.Hold
local Delay = Seam.Delay
local Randomizer = Seam.Randomizer
local Value = Seam.Value

local AnimationScheduler = requirePath("Modules", "AnimationScheduler")

local function countSteps(callback)
	local added = {}
	local originalAdd = AnimationScheduler.Add
	AnimationScheduler.Add = function(stepFunction)
		added[stepFunction] = true
		originalAdd(stepFunction)
	end
	callback()
	AnimationScheduler.Add = originalAdd

	local count = 0
	for stepFunction in added do
		if AnimationScheduler.IsActive(stepFunction) then
			count += 1
		end
	end
	return count
end

local function wait(seconds)
	advance(seconds)
	step(0)
end

it("Hold updates once per interval, with the latest value", function()
	local source = Value(0)
	local hold = Hold(source, 1)
	local seen = {}
	Seam.OnChanged(hold, function()
		table.insert(seen, hold:Get())
	end)

	source:Set(1)
	wait(0.5)
	expect(hold:Get()).toBe(0)

	source:Set(2)
	wait(0.6)
	expect(hold:Get()).toBe(2)

	source:Set(3)
	wait(0.5)
	source:Set(4)
	wait(0.5)
	expect(seen).toEqual({ 2, 4 })

	-- Idle for longer than the interval, so the next change does not wait
	wait(5)
	source:Set(5)
	wait(0)
	expect(hold:Get()).toBe(5)
	hold:Destroy()
end)

it("Hold keeps an even pace while its source keeps changing", function()
	local source = Value(0)
	local hold = Hold(source, 0.25)
	local updates = 0
	Seam.OnChanged(hold, function()
		updates += 1
	end)

	for frame = 1, 41 do
		source:Set(frame)
		wait(0.1)
	end

	-- Just over 4 seconds, at 4 updates a second
	expect(updates).toBe(16)
	hold:Destroy()
end)

it("Delay repeats every change in order, with its timing", function()
	local source = Value("a")
	local delayed = Delay(source, 1)
	local seen = {}
	Seam.OnChanged(delayed, function()
		table.insert(seen, delayed:Get())
	end)

	source:Set("b")
	wait(0.3)
	source:Set("c")
	wait(0.3)
	source:Set("b")
	expect(delayed:Get()).toBe("a")

	wait(0.5)
	expect(seen).toEqual({ "b" })
	wait(0.3)
	expect(seen).toEqual({ "b", "c" })
	wait(0.3)
	expect(seen).toEqual({ "b", "c", "b" })
	delayed:Destroy()
end)

it("Delay passes on nil, and changes that wait follow a new delay time", function()
	local source = Value(1 :: any)
	local delayTime = Value(10)
	local delayed = Delay(source, delayTime)

	source:Set(nil)
	wait(1)
	expect(delayed:Get()).toBe(1)

	delayTime:Set(0.5)
	wait(0)
	expect(delayed:Get()).toBeNil()
	delayed:Destroy()
end)

it("Hold and Delay only run while something is waiting", function()
	local source = Value(0)
	local hold = Hold(source, 1)
	local delayed = Delay(source, 1)

	expect(countSteps(function()
		wait(0)
	end)).toBe(0)
	expect(countSteps(function()
		source:Set(1)
	end)).toBe(2)
	expect(countSteps(function()
		source:Set(2)
		wait(1.5)
	end)).toBe(0)
	expect(hold:Get()).toBe(2)
	expect(delayed:Get()).toBe(2)

	-- Destroyed while waiting
	expect(countSteps(function()
		source:Set(3)
		hold:Destroy()
		delayed:Destroy()
	end)).toBe(0)
	wait(2)
	expect(hold:Get()).toBe(2)
	expect(delayed:Get()).toBe(2)
	expect(source.Dependents).toBeNil()
end)

it("Randomizer picks a number between min and max every interval", function()
	local max = Value(20)
	local randomizer = Randomizer(10, max, 1)
	local first = randomizer:Get()

	wait(0.5)
	expect(randomizer:Get()).toBe(first)
	wait(0.6)
	expect(randomizer:Get() ~= first).toBe(true)

	for _ = 1, 50 do
		wait(1)
		local number = randomizer:Get()
		expect(number >= 10 and number <= 20).toBe(true)
	end

	max:Set(10)
	wait(1)
	expect(randomizer:Get()).toBe(10)
	randomizer:Destroy()
end)

it("Randomizer stops when its scope is destroyed", function()
	local scope = Seam.Scope(Seam)
	local randomizer

	expect(countSteps(function()
		randomizer = scope:Randomizer(0, 1, 0.1)
	end)).toBe(1)

	scope:Destroy()
	local last = randomizer:Get()
	wait(1)
	expect(randomizer:Get()).toBe(last)
end)

it("follows a spring, and drives a property", function()
	local spring = Seam.Spring(0, 10, 1)
	local target = Instance.new("NumberValue")
	local delayed = Delay(spring, 0.5)
	Seam.New(target, { Value = delayed })

	spring:SetTarget(100)
	wait(0.25)
	local early = spring:Get()
	expect(early > 0).toBe(true)
	expect(target.Value).toBe(0)

	advance(0.5)
	step(0)
	expect(target.Value).toBeCloseTo(early)

	delayed:Destroy()
	spring:Destroy()
end)
