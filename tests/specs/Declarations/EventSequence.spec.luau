local EventSequence = Seam.EventSequence
local Scope = Seam.Scope

it("plays keyframes in order and can pause, resume, restart, and stop", function()
	local hits = {}
	local sequence = EventSequence({
		{
			0.2,
			function()
				table.insert(hits, "first")
			end,
		},
		{
			0.2,
			function()
				table.insert(hits, "second")
			end,
		},
	})

	sequence:Pause()
	sequence:Resume()
	sequence:Stop()
	expect(hits).toEqual({})

	sequence:Play()
	sequence:Pause()
	step(1)
	expect(hits).toEqual({})

	sequence:Resume()
	step(0.2)
	expect(hits).toEqual({ "first" })
	step(0.2)
	expect(hits).toEqual({ "first", "second" })

	sequence:Play()
	step(0.4)
	expect(hits).toEqual({ "first", "second", "first", "second" })

	local count = #hits
	sequence:Stop()
	step(1)
	expect(#hits).toBe(count)
end)

it("loops after the delay", function()
	local hits = 0
	local sequence = EventSequence({
		{
			0,
			function()
				hits += 1
			end,
		},
	})
	sequence.Looped = true
	sequence.LoopDelayTime = 0.5

	sequence:Play()
	step(0)
	expect(hits).toBe(1)

	step(0.4)
	expect(hits).toBe(1)

	step(0.2)
	expect(hits).toBe(2)
end)

it("stops when its scope is destroyed", function()
	local hits = 0
	local scope = Scope({ EventSequence = EventSequence })
	local sequence = scope:EventSequence({
		{
			0.5,
			function()
				hits += 1
			end,
		},
	})

	sequence:Play()
	scope:Destroy()
	task.wait()
	step(1)
	expect(hits).toBe(0)
end)

it("rejects malformed keyframes", function()
	expect(function()
		EventSequence({
			now = { 0, function() end },
		})
	end).toThrow("dictionary")

	expect(function()
		EventSequence({
			{ "0", function() end },
		})
	end).toThrow("needs a time")

	expect(function()
		EventSequence({
			{ 0, "go" },
		})
	end).toThrow("needs callback")
end)

it("only warns once that it is deprecated", function()
	EventSequence({}) -- Warns here, unless an earlier spec already used it
	takeWarns()

	EventSequence({})
	expect(takeWarns()).toEqual({})
end)
