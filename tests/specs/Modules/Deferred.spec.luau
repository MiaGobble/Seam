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

it("never reads an old value or misses a listener in random graphs", function()
	local seed = 1

	local function pick(low, high)
		seed = (seed * 1103515245 + 12345) % 2147483648
		return low + math.floor(seed / 65536) % (high - low + 1)
	end

	-- Returns the states, and for each one a function that works its value out from scratch
	local function createGraph(valueCount, computedCount)
		local states, expected = {}, {}

		for index = 1, valueCount do
			local value = Value(pick(0, 5))
			states[index] = value
			expected[index] = function()
				return value:Get()
			end
		end

		for index = valueCount + 1, valueCount + computedCount do
			local first, second, third = pick(1, index - 1), pick(1, index - 1), pick(1, index - 1)
			local limit = pick(2, 7)

			-- Which states it reads depends on the first one
			local function combine(read)
				local start = read(first)
				return (start + read(if start % 2 == 0 then second else third)) % limit
			end

			states[index] = Computed(function(use)
				return combine(function(source)
					return use(states[source])
				end)
			end)
			expected[index] = function()
				return combine(function(source)
					return expected[source]()
				end)
			end
		end

		return states, expected
	end

	local function checkGraph(isDeferred)
		local valueCount = pick(1, 4)
		local states, expected = createGraph(valueCount, pick(2, 10))
		local lastSeen = {}

		for _ = 1, pick(1, 4) do
			local index = pick(1, #states)
			lastSeen[index] = states[index]:Get()
			OnChanged(states[index], function(_, value)
				lastSeen[index] = value
			end)
		end

		if pick(1, 2) == 1 then
			for _ = 1, 10 do
				OnChanged(states[pick(1, valueCount)], function() end)
				OnChanged(states[1], function() end)
			end
		end

		if pick(1, 3) == 1 then
			Seam.Immediate(states[pick(1, #states)])
		end

		local function writeAndRead()
			for _ = 1, 10 do
				local index = pick(1, #states)
				states[pick(1, valueCount)]:Set(pick(0, 5))
				expect(states[index]:Get()).toBe(expected[index]())
			end
		end

		writeAndRead()
		Batch(writeAndRead)
		writeAndRead()

		if isDeferred then
			task.wait()
		end

		for index, value in lastSeen do
			expect(value).toBe(expected[index]())
		end
	end

	for _ = 1, 100 do
		checkGraph(false)
	end

	whileDeferred(function()
		for _ = 1, 100 do
			checkGraph(true)
		end
	end)
end)

it("keeps flushing after a callback yields during a flush", function()
	whileDeferred(function()
		local source = Value(0)
		local finished = {}

		OnChanged(source, function(_, value)
			task.wait()
			table.insert(finished, value)
		end)

		for round = 1, 3 do
			source:Set(round)
			task.wait(0.05)
			expect(#finished).toBe(round)
		end
		expect(finished).toEqual({ 1, 2, 3 })
	end)
end)

-- A state with many readers, where skipping work on repeated writes would be tempting
local function addReaders(state)
	for _ = 1, 10 do
		OnChanged(state, function() end)
	end
end

it("marks readers again when one was read between two writes", function()
	local source = Value(1)
	local doubled = Computed(function(use)
		return use(source) * 2
	end)
	addReaders(source)
	local seen = watch(doubled)
	doubled:Get()

	Batch(function()
		source:Set(2)
		source:Set(3)
		expect(doubled:Get()).toBe(6)
		source:Set(4)
		expect(doubled:Get()).toBe(8)
		source:Set(5)
	end)
	expect(seen[#seen]).toBe(10)
end)

it("marks a reader that was added between two writes", function()
	local source = Value(1)
	local seen
	addReaders(source)

	Batch(function()
		source:Set(2)
		seen = watch(source)
		source:Set(3)
	end)
	expect(seen).toEqual({ 3 })
end)

it("marks a reader that wrote to its own source while it ran", function()
	local source, trigger = Value(1), Value(0)
	local total = Computed(function(use)
		local result = use(trigger) + use(source)
		if result == 11 then
			source:Set(5)
		end
		return result
	end)
	addReaders(source)
	OnChanged(total, function() end)
	total:Get()

	Batch(function()
		trigger:Set(10)
		expect(total:Get()).toBe(11)
		source:Set(6)
		expect(total:Get()).toBe(16)
	end)
end)

it("sends a repeated write once a state becomes immediate", function()
	whileDeferred(function()
		local source = Value(1)
		addReaders(source)
		local seen = watch(source)

		source:Set(2)
		Seam.Immediate(source)
		source:Set(3)
		expect(seen).toEqual({ 3 })
		task.wait()
	end)
end)

it("always reads the latest value of a computed of plain values, and only checks further up when it has to", function()
	local source, other = Value(1), Value(0)
	local doubled = Computed(function(use)
		return use(source) * 2
	end)
	local switched = Computed(function(use)
		return if use(source) > 5 then use(doubled) else use(source)
	end)
	OnChanged(switched, function() end)
	expect(switched:Get()).toBe(1)

	Batch(function()
		other:Set(1)
		source:Set(4)
		expect(doubled:Get()).toBe(8)
		expect(switched:Get()).toBe(4)

		source:Set(6) -- Now reads another computed, so its rank goes up
		expect(switched:Get()).toBe(12)
		source:Set(7)
		expect(switched:Get()).toBe(14)
	end)
end)
