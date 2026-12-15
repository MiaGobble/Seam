local Batch = Seam.Batch
local Value = Seam.Value
local OnChanged = Seam.OnChanged

-- Returns a list that collects every value the state notifies with
local function watch(state)
	local seen = {}
	OnChanged(state, function(_property, value)
		table.insert(seen, value)
	end)

	return seen
end

it("returns the callback results and flushes each signal once", function()
	local state = Value(1)
	local seen = watch(state)

	local first, second = Batch(function(amount)
		state:Set(2)
		state:Set(amount)
		return amount + 1, amount + 2
	end, 3)

	expect(first).toBe(4)
	expect(second).toBe(5)
	expect(state:Get()).toBe(3)
	expect(seen).toEqual({ 3 })
end)

it("waits for the outermost batch before firing", function()
	local state = Value(0)
	local seen = watch(state)

	Batch.Begin()
	Batch.Begin()
	state:Set(1)
	Batch.End()
	expect(seen).toEqual({})
	state:Set(2)
	Batch.End()
	expect(seen).toEqual({ 2 })
end)

it("closes the batch when the callback throws", function()
	local state = Value(1)
	local seen = watch(state)

	expect(function()
		Batch(function()
			state:Set(6)
			error("stopped")
		end)
	end).toThrow("stopped")

	expect(state:Get()).toBe(6)
	expect(seen).toEqual({ 6 })

	state:Set(7)
	expect(seen).toEqual({ 6, 7 })
end)

it("errors when End is called without Begin", function()
	expect(function()
		Batch.End()
	end).toThrow("without a matching Begin")
end)
