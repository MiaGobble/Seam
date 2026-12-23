local Computed = Seam.Computed
local Configure = Seam.Configure
local Immediate = Seam.Immediate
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

it("returns the same state, and rejects anything else", function()
	local state = Value(1)

	expect(Immediate(state)).toBe(state)
	expect(function()
		Immediate(5)
	end).toThrow("expected a Seam state")
end)

it("sends a state's changes right away while others wait", function()
	whileDeferred(function()
		local immediate = Immediate(Value(0))
		local deferred = Value(0)
		local immediateSeen = watch(immediate)
		local deferredSeen = watch(deferred)

		immediate:Set(1)
		expect(immediateSeen).toEqual({ 1 })

		deferred:Set(1)
		expect(deferredSeen).toEqual({})

		task.wait()
		expect(deferredSeen).toEqual({ 1 })
	end)
end)

it("reaches an immediate computed through every state it depends on", function()
	whileDeferred(function()
		local count = Value(1)
		local doubled = Computed(function(use)
			return use(count) * 2
		end)
		local label = Computed(function(use)
			return `x{use(doubled)}`
		end)
		local seen = watch(label)
		label:Get()

		Immediate(label)
		count:Set(2)
		expect(seen).toEqual({ "x4" })
	end)
end)

it("covers states an immediate computed starts reading later", function()
	whileDeferred(function()
		local isOn = Value(false)
		local count = Value(1)
		local shown = Immediate(Computed(function(use)
			return if use(isOn) then use(count) else 0
		end))
		local seen = watch(shown)
		shown:Get()

		isOn:Set(true)
		count:Set(5)
		expect(seen).toEqual({ 1, 5 })
	end)
end)

it("still waits for an open batch", function()
	whileDeferred(function()
		local state = Immediate(Value(0))
		local seen = watch(state)

		Seam.Batch(function()
			state:Set(1)
			state:Set(2)
			expect(seen).toEqual({})
		end)
		task.wait()
		expect(seen).toEqual({ 2 })
	end)
end)

it("does not wait for a flush that is already on its way", function()
	whileDeferred(function()
		local deferred = Value(0)
		local immediate = Immediate(Value(0))
		local seen = watch(immediate)
		watch(deferred)

		deferred:Set(1)
		immediate:Set(1)
		expect(seen).toEqual({ 1 })

		task.wait()
		expect(seen).toEqual({ 1 })
	end)
end)
