local Sequenced = Seam.Sequenced
local Value = Seam.Value

-- Waits in these specs go slightly past each keyframe, because adding up times is not exact
local function wait(seconds)
	advance(seconds)
	step(0)
end

local function returns(value)
	return function()
		return value
	end
end

it("holds what the latest callback returned", function()
	local sequenced = Sequenced({ { 0.5, returns("a") }, { 0.5, returns("b") }, { 1, returns("c") } })

	expect(Seam.IsState(sequenced)).toBe(true)
	expect(sequenced:Get()).toBeNil()
	wait(0.26)
	expect(sequenced:Get()).toBeNil()
	wait(0.25)
	expect(sequenced:Get()).toBe("a")
	wait(0.5)
	expect(sequenced:Get()).toBe("b")
	wait(1)
	expect(sequenced:Get()).toBe("c")
	wait(10)
	expect(sequenced:Get()).toBe("c")
end)

it("runs every callback that is due after a long frame, in order", function()
	local hits = {}
	Sequenced({
		{
			0.5,
			function()
				table.insert(hits, 1)
			end,
		},
		{
			0.5,
			function()
				table.insert(hits, 2)
			end,
		},
	})

	wait(5)
	expect(hits).toEqual({ 1, 2 })
end)

it("loops with a delay, without losing time", function()
	local count = 0
	local sequenced = Sequenced({
		{
			0.5,
			function()
				count += 1
				return count
			end,
		},
	}, { Looped = true, LoopDelayTime = 0.5 })

	wait(0.51)
	expect(sequenced:Get()).toBe(1)
	wait(0.75)
	expect(sequenced:Get()).toBe(1)
	wait(0.25)
	expect(sequenced:Get()).toBe(2)

	-- 0.3 second frames don't line up with the 1 second loop
	for _ = 1, 34 do
		wait(0.3)
	end
	expect(sequenced:Get()).toBe(12)
	sequenced:Destroy()
end)

it("loops once a frame when it has no waits", function()
	local count = 0
	local sequenced = Sequenced({
		{
			0,
			function()
				count += 1
			end,
		},
	}, { Looped = true })

	expect(count).toBe(1)
	wait(1)
	wait(1)
	expect(count).toBe(3)
	sequenced:Destroy()
end)

it("starts with a value when its first keyframe has no wait, so it can drive properties and animations", function()
	local sequenced = Sequenced({ { 0, returns(0) }, { 1, returns(10) } }, { Looped = true, LoopDelayTime = 1 })
	local tween = Seam.Tween(sequenced, { Time = 0.5 })
	local direct = Seam.New("NumberValue", { Value = sequenced })
	local animated = Seam.New("NumberValue", { Value = tween })
	expect(sequenced:Get()).toBe(0)

	wait(1.01)
	expect(direct.Value).toBe(10)
	expect(animated.Value).toBe(0)
	wait(0.6)
	expect(animated.Value).toBeCloseTo(10)

	wait(0.5)
	expect(direct.Value).toBe(0)
	wait(0.6)
	expect(animated.Value).toBeCloseTo(0)

	tween:Destroy()
	sequenced:Destroy()
end)

it("pauses, resumes, and starts over once finished", function()
	local isPlaying = Value(false)
	local sequenced = Sequenced({ { 1, returns("a") }, { 1, returns("b") } }, { IsPlaying = isPlaying })

	wait(5)
	expect(sequenced:Get()).toBeNil()

	isPlaying:Set(true)
	wait(1.01)
	expect(sequenced:Get()).toBe("a")
	wait(0.5)
	isPlaying:Set(false)
	wait(5)
	expect(sequenced:Get()).toBe("a")

	isPlaying:Set(true)
	wait(0.5)
	expect(sequenced:Get()).toBe("b")

	isPlaying:Set(false)
	isPlaying:Set(true)
	wait(1.01)
	expect(sequenced:Get()).toBe("a")
	sequenced:Destroy()
end)

it("starts looping again when Looped turns on after it finished", function()
	local looped = Value(false)
	local count = 0
	local sequenced = Sequenced({
		{
			1,
			function()
				count += 1
			end,
		},
	}, { Looped = looped })

	wait(3)
	expect(count).toBe(1)
	looped:Set(true)
	wait(0)
	wait(0)
	expect(count).toBe(1) -- The time it spent finished does not count
	wait(1.01)
	expect(count).toBe(2)
	sequenced:Destroy()
end)

it("can be paused or destroyed by its own callback", function()
	local isPlaying = Value(true)
	local paused = Sequenced({
		{
			0,
			function()
				isPlaying:Set(false)
				return "a"
			end,
		},
		{ 0, returns("b") },
	}, { IsPlaying = isPlaying })

	wait(1)
	expect(paused:Get()).toBe("a")
	isPlaying:Set(true)
	wait(0)
	expect(paused:Get()).toBe("b")

	local scope = Seam.Scope(Seam)
	local hits = 0
	scope:Sequenced({
		{
			0.5,
			function()
				hits += 1
				scope:Destroy()
			end,
		},
		{
			0,
			function()
				hits += 1
			end,
		},
	}, { Looped = true })

	wait(1)
	wait(1)
	expect(hits).toBe(1)
	paused:Destroy()
end)

it("does nothing when it is empty, and rejects malformed keyframes", function()
	expect(Sequenced({}, { Looped = true }):Get()).toBeNil()
	wait(1)

	expect(function()
		Sequenced({ now = { 0, function() end } } :: any)
	end).toThrow("got a dictionary")
	expect(function()
		Sequenced({ { "0", function() end } })
	end).toThrow("keyframe 1 needs a time")
	expect(function()
		Sequenced({ { 0, "go" } })
	end).toThrow("keyframe 1 needs a callback")
end)
