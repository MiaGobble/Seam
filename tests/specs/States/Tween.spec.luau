local Tween = Seam.Tween
local Value = Seam.Value
local OnChanged = Seam.OnChanged

it("interpolates toward the target over the tween duration", function()
	local tween = Tween(0, { Time = 1 })
	expect(tween:Get()).toBe(0)
	expect(tween:GetTweenInfo().Time).toBe(1)

	tween:SetTarget(10)
	advance(0.25)
	step(0)
	expect(tween:Get()).toBeCloseTo(2.5)

	local fires = 0
	OnChanged(tween, function()
		fires += 1
	end)

	advance(0.75)
	step(0)
	expect(tween:Get()).toBeCloseTo(10)
	expect(fires).toBe(1)

	step(0)
	expect(fires).toBe(1)
end)

it("reads tween info from a state and can snap the current value", function()
	local info = Value({ Time = 1 })
	local tween = Tween(0, info)
	tween:SetTarget(10)

	advance(0.25)
	step(0)
	expect(tween:Get()).toBeCloseTo(2.5)

	info:Set({ Time = 0.25 })
	step(0)
	expect(tween:Get()).toBeCloseTo(10)

	tween:Set(4)
	step(0)
	expect(tween:Get()).toBeCloseTo(4)
end)

it("follows a state used as the goal", function()
	local goal = Value(0)
	local tween = Tween(goal, { Time = 1 })

	goal:Set(8)
	step(0)
	advance(1)
	step(0)
	expect(tween:Get()).toBeCloseTo(8)
end)

it("sleeps until its target changes and ignores a target it already has", function()
	local reads = 0
	local info = setmetatable({}, {
		__index = function(_, key)
			if key == "Time" then
				reads += 1
				return 1
			end

			return nil
		end,
	})
	local goal = Value(0)
	local tween = Tween(goal, info)

	step(0)
	tween:SetTarget(0)
	step(0)
	expect(reads).toBe(0)

	goal:Set(10)
	advance(1.01) -- Slightly over, because adding up times is not exact
	step(0)
	expect(tween:Get()).toBeCloseTo(10)

	local settledReads = reads
	step(0)
	expect(reads).toBe(settledReads)
end)

it("snaps at once when the duration is zero", function()
	local tween = Tween(0, { Time = 0 })
	tween:SetTarget(5)
	expect(tween:Get()).toBe(5)
end)

it("snaps values that cannot be interpolated", function()
	local tween = Tween("Closed", { Time = 1 })
	tween:SetTarget("Open")
	expect(tween:Get()).toBe("Open")
	step(0)
	expect(tween:Get()).toBe("Open")
end)

it("stops following its source once destroyed", function()
	local goal = Value(0)
	local tween = Tween(goal, { Time = 1 })
	expect(#goal.Dependents).toBe(1)

	tween:Destroy()
	expect(goal.Dependents).toBeNil()

	goal:Set(10)
	expect(#takeErrors()).toBe(0)
end)

it("multiplies its time by a random amount within the change", function()
	local info = { Time = 1 }
	local positions = {}

	for _ = 1, 20 do
		local tween = Tween(0, info)
		expect(tween:RandomizeTime(0.5)).toBe(tween)
		expect(tween:GetTweenInfo()).toBe(info)

		tween:SetTarget(1)
		advance(0.4)
		step(0)

		-- 0.4 seconds in, a time from 0.5 to 1.5 is between 80% and 27% done
		expect(tween:Get() > 0.26 and tween:Get() < 0.81).toBe(true)
		table.insert(positions, tween:Get())
		tween:Destroy()
	end

	table.sort(positions)
	expect(positions[20] - positions[1] > 0.01).toBe(true)
end)
