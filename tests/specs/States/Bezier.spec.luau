local Bezier = Seam.Bezier
local Value = Seam.Value

it("evaluates a quadratic curve and clamps alpha", function()
	local curve = Bezier(0.5, 0, 100, 0)
	expect(curve:Get()).toBe(50)
	expect(curve:GetAlpha()).toBe(0.5)
	expect(curve:GetOrigin()).toBe(0)
	expect(curve:GetMidpoint()).toBe(100)
	expect(curve:GetTarget()).toBe(0)

	local atStart = Bezier(-2, 3, 9, 12)
	local atEnd = Bezier(4, 3, 9, 12)
	expect(atStart:Get()).toBe(3)
	expect(atEnd:Get()).toBe(12)
end)

it("follows state inputs and can be rebound", function()
	local alpha = Value(0)
	local origin = Value(0)
	local curve = Bezier(alpha, origin, 10, 20)

	expect(curve:Get()).toBe(0)
	expect(curve:GetAlpha()).toBe(alpha)

	alpha:Set(1)
	expect(curve:Get()).toBe(20)

	local nextAlpha = Value(0)
	curve:SetAlpha(nextAlpha)
	curve:SetOrigin(5)
	expect(curve:GetAlpha()).toBe(nextAlpha)
	expect(curve:Get()).toBe(5)

	curve:Set(7)
	expect(curve:Get()).toBe(7)
end)

it("interpolates Vector3 components", function()
	local curve = Bezier(0.5, Vector3.new(0, 0, 0), Vector3.new(0, 10, 0), Vector3.new(0, 0, 0))
	local value = curve:Get()

	expect(value.X).toBeCloseTo(0)
	expect(value.Y).toBeCloseTo(5)
	expect(value.Z).toBeCloseTo(0)
end)

it("rejects alpha or points that do not share a type", function()
	expect(function()
		Bezier("fast", 0, 1, 2)
	end).toThrow("Bezier alpha must resolve to a number")

	expect(function()
		Bezier(0, 0, "mid", 2)
	end).toThrow("must resolve to the same type")
end)

it("notifies once when Set replaces all three points", function()
	local curve = Bezier(0.5, 0, 100, 0)
	local seen = {}
	curve:Get()
	Seam.OnChanged(curve, function(_, value)
		table.insert(seen, value)
	end)

	curve:Set(7)
	expect(seen).toEqual({ 7 })

	expect(function()
		curve:SetOrigin("left")
	end).toThrow("must resolve to the same type")
	expect(curve:Get()).toBe(7)
end)

it("reads the latest point before a deferred flush", function()
	local alpha = Value(0)
	local curve = Bezier(alpha, 0, 10, 20)
	local label = Seam.Computed(function(use)
		return `at {use(curve)}`
	end)
	Seam.OnChanged(label, function() end)
	expect(label:Get()).toBe("at 0")

	Seam.Configure({ DeferUpdates = true })
	alpha:Set(1)
	local point, text = curve:Get(), label:Get()
	Seam.Configure({ DeferUpdates = false })

	expect(point).toBe(20)
	expect(text).toBe("at 20")
	task.wait()
end)

it("stops following its inputs once destroyed", function()
	local alpha = Value(0)
	local curve = Bezier(alpha, 0, 10, 20)
	expect(curve:Get()).toBe(0)

	curve:Destroy()
	expect(alpha.Dependents).toBeNil()
	alpha:Set(1)
	expect(curve:Get()).toBe(0)
end)
