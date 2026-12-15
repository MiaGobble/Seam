local Tween = Seam.Tween
local Computed = Seam.Computed
local OnChanged = Seam.OnChanged

it("updates every moving state in one graph flush per frame", function()
	local first = Tween(0, { Time = 1 })
	local second = Tween(0, { Time = 1 })
	local runs = 0
	local total = Computed(function(use)
		runs += 1
		return use(first) + use(second)
	end)
	OnChanged(total, function() end)

	expect(total:Get()).toBe(0)
	first:SetTarget(10)
	second:SetTarget(10)

	local runsBefore = runs
	advance(0.5)
	step(0)
	expect(runs - runsBefore).toBe(1)
	expect(total:Get()).toBeCloseTo(10)
end)

it("stops stepping a state once it is destroyed", function()
	local tween = Tween(0, { Time = 1 })
	local fires = 0
	OnChanged(tween, function()
		fires += 1
	end)

	tween:SetTarget(10)
	tween:Destroy()
	advance(0.5)
	step(0)
	expect(fires).toBe(0)
end)
