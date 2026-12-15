local Rendered = Seam.Rendered
local OnChanged = Seam.OnChanged

it("runs once on read and again on each frame with the elapsed time", function()
	local samples = {}
	local rendered = Rendered(function(deltaTime)
		table.insert(samples, deltaTime)
		return #samples
	end)

	expect(rendered:Get()).toBe(1)
	expect(samples[1]).toBe(0)

	advance(0.25)
	step(0.25)
	expect(samples[2]).toBeCloseTo(0.25)
	expect(rendered:Get()).toBe(2)

	rendered:Destroy()
	advance(0.25)
	step(0.25)
	expect(#samples).toBe(2)
end)

it("does not notify listeners when the frame value stays the same", function()
	local rendered = Rendered(function()
		return 1
	end)

	expect(rendered:Get()).toBe(1)

	local fires = 0
	OnChanged(rendered, function()
		fires += 1
	end)

	advance(0.25)
	step(0.25)
	expect(rendered:Get()).toBe(1)
	expect(fires).toBe(0)
end)
