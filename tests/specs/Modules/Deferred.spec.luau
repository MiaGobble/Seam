local Batch = Seam.Batch
local Computed = Seam.Computed
local Configure = Seam.Configure
local Effect = Seam.Effect
local OnChanged = Seam.OnChanged
local Value = Seam.Value

local function watch(state)
	local seen = {}
	OnChanged(state, function(_, value)
		table.insert(seen, value)
	end)

	return seen
end

-- Turned off again even if the test fails, so other specs are not affected
local function whileDeferred(callback)
	Configure({ DeferUpdates = true })

	local isSuccess, message = pcall(callback)

	Configure({ DeferUpdates = false })
	assert(isSuccess, message)
end

it("runs readers once, after the current code, with the last value", function()
	whileDeferred(function()
		local first = Value(1)
		local second = Value(1)
		local runs = {}

		Effect(function(use)
			table.insert(runs, use(first) + use(second))
		end)
		expect(runs).toEqual({ 2 })

		first:Set(2)
		first:Set(3)
		second:Set(4)
		expect(runs).toEqual({ 2 })

		task.wait()
		expect(runs).toEqual({ 2, 7 })
	end)
end)

it("updates bound properties when the flush runs", function()
	whileDeferred(function()
		local name = Value("First")
		local folder = Seam.New("Folder", { Name = name })
		expect(folder.Name).toBe("First")

		name:Set("Second")
		expect(folder.Name).toBe("First")

		task.wait()
		expect(folder.Name).toBe("Second")
	end)
end)

it("reads the latest value through a chain before the flush", function()
	whileDeferred(function()
		local count = Value(1)
		local runs = 0
		local doubled = Computed(function(use)
			runs += 1
			return use(count) * 2
		end)
		local label = Computed(function(use)
			return `x{use(doubled)}`
		end)
		local seen = watch(label)
		expect(label:Get()).toBe("x2")

		count:Set(5)
		expect(label:Get()).toBe("x10")
		expect(label:Get()).toBe("x10")
		expect(seen).toEqual({})

		task.wait()
		expect(seen).toEqual({ "x10" })
		expect(runs).toBe(2) -- The read did the work, so the flush did not repeat it
	end)
end)

it("reads the latest value through a chain inside a batch", function()
	local count = Value(1)
	local doubled = Computed(function(use)
		return use(count) * 2
	end)
	local label = Computed(function(use)
		return `x{use(doubled)}`
	end)
	local seen = watch(label)
	label:Get()

	Batch(function()
		count:Set(5)
		expect(label:Get()).toBe("x10")
		count:Set(6)
		expect(label:Get()).toBe("x12")
		expect(seen).toEqual({})
	end)
	expect(seen).toEqual({ "x12" })
end)

it("runs writes made during the flush in the same flush", function()
	whileDeferred(function()
		local source = Value(1)
		local copy = Value(1)
		local seen = watch(copy)

		OnChanged(source, function(_, value)
			copy:Set(value)
		end)

		source:Set(2)
		task.defer(function()
			expect(seen).toEqual({ 2 })
		end)
		task.wait()
		expect(seen).toEqual({ 2 })
	end)
end)

it("keeps flushing after a reader throws", function()
	whileDeferred(function()
		local source = Value(1)
		local shouldThrow = false

		Effect(function(use)
			use(source)

			if shouldThrow then
				error("broken effect")
			end
		end)
		local seen = watch(source)

		shouldThrow = true
		source:Set(2)
		task.wait()
		expect(takeErrors()[1]).toContain("broken effect")
		expect(seen).toEqual({ 2 })

		source:Set(3)
		task.wait()
		expect(seen).toEqual({ 2, 3 })
	end)
end)

it("holds updates for a batch that is still open when the flush comes", function()
	whileDeferred(function()
		local state = Value(0)
		local seen = watch(state)

		state:Set(1)
		Batch.Begin()
		task.wait()
		expect(seen).toEqual({})

		Batch.End()
		task.wait()
		expect(seen).toEqual({ 1 })
	end)
end)

it("sends animation updates within their frame", function()
	whileDeferred(function()
		local tween = Seam.Tween(0, { Time = 1 })
		local seen = watch(tween)

		tween:SetTarget(10)
		advance(0.5)
		step(0)
		expect(seen).toEqual({ 5 })
		tween:Destroy()
	end)
end)

it("still runs a waiting flush after deferring is turned off", function()
	local state = Value(0)
	local seen = watch(state)

	whileDeferred(function()
		state:Set(1)
	end)
	expect(seen).toEqual({})

	task.wait()
	expect(seen).toEqual({ 1 })
end)
