local Configure = Seam.Configure
local Configuration = requirePath("Modules", "Configuration")
local UpdateSignals = requirePath("Modules", "UpdateSignals")

it("stores settings for Seam's internals to read", function()
	Configure({ TestSetting = 5 })

	expect(Configuration.Get("TestSetting")).toBe(5)
end)

it("keeps settings that a later call leaves out", function()
	Configure({ FirstTestSetting = "a", SecondTestSetting = "b" })
	Configure({ SecondTestSetting = "c" })

	expect(Configuration.Get("FirstTestSetting")).toBe("a")
	expect(Configuration.Get("SecondTestSetting")).toBe("c")
end)

it("defaults MaxAnimationFPS to no limit", function()
	expect(Configuration.Get("MaxAnimationFPS")).toBe(math.huge)
end)

it("limits how often tweens update with MaxAnimationFPS", function()
	Configure({ MaxAnimationFPS = 10 })

	local tween = Seam.Tween(0, { Time = 1 })
	tween:SetTarget(10)

	advance(0.5)
	step(0)
	expect(tween:Get()).toBeCloseTo(5)

	advance(0.05) -- Too soon for the next frame at 10 FPS
	step(0)
	expect(tween:Get()).toBeCloseTo(5)

	advance(0.06) -- The tween keeps its speed, it just updates less often
	step(0)
	expect(tween:Get()).toBeCloseTo(6.1)

	Configure({ MaxAnimationFPS = math.huge })
	tween:Destroy()
end)

it("rejects a MaxAnimationFPS that is not a positive number", function()
	expect(function()
		Configure({ MaxAnimationFPS = 0 })
	end).toThrow("must be above 0")

	expect(function()
		Configure({ MaxAnimationFPS = "fast" })
	end).toThrow("must be a number")

	expect(Configuration.Get("MaxAnimationFPS")).toBe(math.huge)
end)

it("limits how often Rendered runs with MaxRenderedFPS", function()
	Configure({ MaxRenderedFPS = 10 })

	local deltaTimes = {}
	local rendered = Seam.Rendered(function(deltaTime)
		table.insert(deltaTimes, deltaTime)
		return #deltaTimes
	end)

	rendered:Get()

	advance(0.5)
	step(0.5)
	expect(#deltaTimes).toBe(2)

	advance(0.05) -- Too soon for the next run at 10 FPS
	step(0.05)
	expect(#deltaTimes).toBe(2)

	advance(0.06) -- The callback is told about both frames' worth of time
	step(0.06)
	expect(#deltaTimes).toBe(3)
	expect(deltaTimes[3]).toBeCloseTo(0.11)

	Configure({ MaxRenderedFPS = math.huge })
	rendered:Destroy()
end)

it("uses Seam's frame signal until AnimationSignal is set", function()
	expect(Configuration.Get("AnimationSignal")).toBeNil()
	expect(UpdateSignals.GetAnimationSignal()).toBe(UpdateSignals.OnFramePreUpdate)
end)

it("moves running animations onto a custom AnimationSignal", function()
	local callbacks = {}
	local customSignal = {}

	function customSignal:Connect(callback)
		table.insert(callbacks, callback)

		return {
			Disconnect = function()
				table.remove(callbacks, table.find(callbacks, callback))
			end,
		}
	end

	local tween = Seam.Tween(0, { Time = 1 })
	tween:SetTarget(10)

	Configure({ AnimationSignal = customSignal })
	expect(#callbacks).toBe(1)

	advance(0.25) -- The old signal no longer steps the tween
	step(0)
	expect(tween:Get()).toBe(0)

	callbacks[1]()
	expect(tween:Get()).toBeCloseTo(2.5)

	Configure({ AnimationSignal = UpdateSignals.OnFramePreUpdate })
	expect(#callbacks).toBe(0)

	advance(0.25)
	step(0)
	expect(tween:Get()).toBeCloseTo(5)

	tween:Destroy()
end)

it("rejects an AnimationSignal that is not a signal", function()
	expect(function()
		Configure({ AnimationSignal = "Heartbeat" })
	end).toThrow("must be a signal")

	expect(function()
		Configure({ AnimationSignal = {} })
	end).toThrow("must be a signal")
end)

it("lets a Value change type with IgnoreValueType", function()
	expect(Configuration.Get("IgnoreValueType")).toBe(false)

	Configure({ IgnoreValueType = true })

	local state = Seam.Value(1)
	state:Set("one")
	expect(state:Get()).toBe("one")

	Configure({ IgnoreValueType = false })

	expect(function() -- Locked again, to the type it holds now
		state:Set(1)
	end).toThrow("Invalid value type!")

	state:Set("two")
	expect(state:Get()).toBe("two")
end)

it("edits tables in place with CloneTableValues off, and still notifies", function()
	expect(Configuration.Get("CloneTableValues")).toBe(true)

	Configure({ CloneTableValues = false })

	local inventory = { Weapons = { "Sword" } }
	local state = Seam.Value(inventory)
	expect(state:Get()).toBe(inventory)

	local fires = 0
	Seam.OnChanged(state, function()
		fires += 1
	end)

	state:TableInsert("Bow", { "Weapons" })
	expect(state:Get()).toBe(inventory)
	expect(inventory.Weapons).toEqual({ "Sword", "Bow" })

	state:TableSet("Axe", { "Weapons", 1 })
	state:TableRemove(2, { "Weapons" })
	expect(inventory.Weapons).toEqual({ "Axe" })
	expect(fires).toBe(3)

	state:Lock()
	expect(function()
		state:TableInsert("Shield", { "Weapons" })
	end).toThrow("Attempt to modify value when locked.")
	expect(inventory.Weapons).toEqual({ "Axe" }) -- A locked value is not edited

	Configure({ CloneTableValues = true })
end)

it("copies tables by default", function()
	local inventory = { Weapons = { "Sword" } }
	local state = Seam.Value(inventory)

	state:TableInsert("Bow", { "Weapons" })
	expect(state:Get() == inventory).toBe(false)
	expect(inventory.Weapons).toEqual({ "Sword" })
end)

it("sends every update right away with AllowBatching off", function()
	expect(Configuration.Get("AllowBatching")).toBe(true)

	Configure({ AllowBatching = false })

	local state = Seam.Value(1)
	local seen = {}
	Seam.OnChanged(state, function(_property, value)
		table.insert(seen, value)
	end)

	local result = Seam.Batch(function()
		state:Set(2)
		expect(seen).toEqual({ 2 }) -- Not held until the batch ends
		state:Set(3)
		return "done"
	end)

	expect(result).toBe("done")
	expect(seen).toEqual({ 2, 3 })

	Configure({ AllowBatching = true })

	Seam.Batch(function()
		state:Set(4)
		state:Set(5)
	end)
	expect(seen).toEqual({ 2, 3, 5 })
end)

it("reopens a destroyed scope with AllowScopeReuse on", function()
	expect(Configuration.Get("AllowScopeReuse")).toBe(false)

	local scope = Seam.Scope(Seam)
	local inner = scope:InnerScope()
	scope:Destroy()

	-- Off: a destroyed scope warns and does nothing
	expect(scope:AddObject(function() end)).toBe(nil)
	local warns = takeWarns()
	expect(warns[#warns]).toContain("already destroyed")
	local warnCount = #warns

	Configure({ AllowScopeReuse = true })

	local state = scope:Value(1)
	expect(state:Get()).toBe(1)
	expect(#takeWarns()).toBe(warnCount)

	-- The reopened scope cleans up again, and destroying it twice is quiet
	local cleaned = false
	scope:AddObject(function()
		cleaned = true
	end)
	scope:Destroy()
	scope:Destroy()
	expect(cleaned).toBe(true)
	expect(#takeWarns()).toBe(warnCount)

	-- An inner scope rejoins its parent when the parent is open
	local parent = Seam.Scope(Seam)
	local child = parent:InnerScope()
	local childCleaned = false
	child:Destroy()
	child:AddObject(function()
		childCleaned = true
	end)
	parent:Destroy()
	expect(childCleaned).toBe(true)

	inner:Destroy()
	Configure({ AllowScopeReuse = false })
end)
