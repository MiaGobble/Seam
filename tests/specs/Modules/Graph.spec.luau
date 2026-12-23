local Value = Seam.Value
local Computed = Seam.Computed
local Effect = Seam.Effect
local OnChanged = Seam.OnChanged

local function failAt(value, failingValue)
	if value == failingValue then
		error("boom")
	end

	return value
end

it("keeps running other effects after one throws, and reports the error", function()
	local source = Value(0)
	local unrelated = Value(0)
	local seenByFailing, seenBySibling, seenByUnrelated

	Effect(function(use)
		seenByFailing = failAt(use(source), 1)
	end)
	Effect(function(use)
		seenBySibling = use(source)
	end)
	Effect(function(use)
		seenByUnrelated = use(unrelated)
	end)

	source:Set(1)
	expect(seenBySibling).toBe(1)
	expect(#takeErrors()).toBe(1)
	expect(takeErrors()[1]).toContain("boom")

	unrelated:Set(5)
	expect(seenByUnrelated).toBe(5)

	source:Set(2)
	expect(seenByFailing).toBe(2)
	expect(#takeErrors()).toBe(1)
end)

it("runs a listener again after it throws", function()
	local source = Value(0)
	local seen = 0

	OnChanged(source, function(_, value)
		seen = failAt(value, 1)
	end)

	source:Set(1)
	expect(seen).toBe(0)
	source:Set(2)
	expect(seen).toBe(2)
end)

it("runs later ranks after an earlier one throws", function()
	local source = Value(0)
	local doubled = Computed(function(use)
		return use(source) * 2
	end)
	local seen = 0

	Effect(function(use)
		failAt(use(source), 1)
	end)
	Effect(function(use)
		seen = use(doubled)
	end)

	source:Set(1)
	expect(seen).toBe(2)
end)

it("keeps an outer effect tracking when a flush it started throws", function()
	local trigger = Value(0)
	local readAfter = Value(0)
	local seen = nil

	Effect(function(use)
		failAt(use(trigger), 1)
	end)
	Effect(function(use)
		trigger:Set(1)
		seen = use(readAfter)
	end)

	expect(#takeErrors()).toBe(1)
	readAfter:Set(5)
	expect(seen).toBe(5)
end)

it("keeps a computed's last value when it throws, and recovers through a deep chain", function()
	local source = Value(0)
	local last = Computed(function(use)
		return failAt(use(source), 1)
	end)

	for _ = 1, 300 do
		local previous = last
		last = Computed(function(use)
			return use(previous)
		end)
	end

	local seen = nil
	Effect(function(use)
		seen = use(last)
	end)

	source:Set(1)
	expect(last:Get()).toBe(0)
	source:Set(2)
	expect(seen).toBe(2)
end)

it("throws to the creator when an effect fails its first run, and leaves the outer effect tracking", function()
	local readAfter = Value(0)
	local seen = nil
	local innerError = nil

	Effect(function(use)
		local _, message = pcall(Effect, function()
			error("first run")
		end)

		innerError = message
		seen = use(readAfter)
	end)

	expect(innerError).toContain("first run")
	readAfter:Set(5)
	expect(seen).toBe(5)
end)

it("keeps its links right as reads are added, dropped, reordered and repeated", function()
	local sources, order = {}, Value({})
	for index = 1, 6 do
		sources[index] = Value(index)
	end

	local runs = 0
	local list = Computed(function(use)
		runs += 1
		local result = {}
		for _, index in use(order) do
			table.insert(result, use(sources[index]))
		end
		return result
	end)
	OnChanged(list, function() end)
	list:Get()

	local orders =
		{ { 1, 2, 3 }, { 3, 2, 1 }, { 1, 1, 4 }, { 4 }, {}, { 5, 6, 5, 2, 1 }, { 5, 2 }, { 2, 5, 6, 3, 4, 1 } }
	for _, reads in orders do
		order:Set(reads)

		for index, source in sources do
			local before = runs
			source:Set(source:Get() + 10)
			expect(runs - before).toBe(if table.find(reads, index) then 1 else 0)
		end

		local expected = {}
		for position, index in reads do
			expected[position] = sources[index]:Get()
		end
		expect(list:Get()).toEqual(expected)
	end

	list:Destroy()
	for _, source in sources do
		expect(source.Dependents).toBeNil()
	end
end)

it("keeps its links right when a source is destroyed while it runs", function()
	local first, last = Value(1), Value(1)
	local doomed = Computed(function()
		return 1
	end)
	local shouldDestroy = Value(false)
	local total = Computed(function(use)
		local result = use(doomed) + use(first)
		if use(shouldDestroy) then
			doomed:Destroy()
		end
		return result + use(last)
	end)
	OnChanged(total, function() end)
	expect(total:Get()).toBe(3)

	shouldDestroy:Set(true)
	last:Set(5)
	expect(total:Get()).toBe(7)
	first:Set(5)
	expect(total:Get()).toBe(11)
end)

it("keeps its links right when it destroys a source it already read", function()
	local kept, dropped, added, trigger = Value(1), Value(1), Value(1), Value(false)
	local doomed = Computed(function()
		return 1
	end)

	local total = Computed(function(use)
		if not use(trigger) then
			return use(doomed) + use(dropped) + use(kept)
		end

		local result = use(doomed) + use(added) + use(kept)
		doomed:Destroy()
		return result
	end)
	OnChanged(total, function() end)
	expect(total:Get()).toBe(3)

	trigger:Set(true)
	expect(#total).toBe(6) -- Three sources, each with its index
	expect(#kept.Dependents).toBe(1)
	expect(dropped.Dependents).toBeNil()

	kept:Set(5)
	expect(total:Get()).toBe(7)
	added:Set(5)
	expect(total:Get()).toBe(11)

	total:Destroy()
	for _, source in { kept, added, trigger } do
		expect(source.Dependents).toBeNil()
	end
end)
