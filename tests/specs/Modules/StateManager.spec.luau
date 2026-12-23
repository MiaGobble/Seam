local Value = Seam.Value
local Computed = Seam.Computed

local StateManager = requirePath("Modules", "StateManager")

-- collectgarbage("collect") is not available, so allocate until unused tables are gone
local function collectUnused()
	for _ = 1, 3 do
		local canary = setmetatable({ {} }, { __mode = "v" })

		while canary[1] ~= nil do
			table.create(1000)
		end
	end
end

it("copies a state onto a Seam object through its setter when the source changes", function()
	local source = Value("Open")
	local target = Seam.Spring("Closed", 20, 1)
	local bucket = StateManager.AttachStateToObject(target, {
		Value = function()
			return source:Get()
		end,
		PropertyName = "Target",
		Source = source,
	})

	expect(target:Get()).toBe("Open")
	source:Set("Hidden")
	expect(target:Get()).toBe("Hidden")

	bucket:Destroy()
	source:Set("Ignored")
	expect(target:Get()).toBe("Hidden")
end)

it("updates an instance property from the heartbeat", function()
	local folder = Instance.new("Folder")
	local current = "Panel"
	local reads = 0
	local bucket = StateManager.AttachStateToObject(folder, {
		Value = function()
			reads += 1
			return current
		end,
		PropertyName = "Name",
	})

	expect(folder.Name).toBe("Panel")

	step(0)
	local readsAfterRepeat = reads
	expect(folder.Name).toBe("Panel")

	current = "Drawer"
	step(0)
	expect(folder.Name).toBe("Drawer")
	expect(reads > readsAfterRepeat).toBe(true)

	bucket:Destroy()
	current = "Ignored"
	step(0)
	expect(folder.Name).toBe("Drawer")
end)

it("replaces a previous binding of the same source, object, and property", function()
	local folder = Instance.new("Folder")
	local source = Value("Panel")
	local reads = 0
	StateManager.AttachStateToObject(folder, {
		Value = function()
			reads += 1
			return source:Get()
		end,
		PropertyName = "Name",
		Source = source,
	})
	local readsAfterFirst = reads

	StateManager.AttachStateToObject(folder, {
		Value = function()
			reads += 1
			return source:Get()
		end,
		PropertyName = "Name",
		Source = source,
	})

	local readsAfterSecond = reads
	expect(readsAfterSecond > readsAfterFirst).toBe(true)

	source:Set("Drawer")
	expect(reads - readsAfterSecond).toBe(1)
	expect(folder.Name).toBe("Drawer")
end)

it("updates an instance bound to a Value as soon as it changes, without a heartbeat", function()
	local folder = Instance.new("Folder")
	local name = Value("Panel")
	name:Bind(folder, "Name")

	expect(folder.Name).toBe("Panel")
	name:Set("Drawer")
	expect(folder.Name).toBe("Drawer")
end)

it("updates an instance bound to a Computed as soon as it changes, without a heartbeat", function()
	local folder = Instance.new("Folder")
	local source = Value("Panel")
	local label = Computed(function(use)
		return `{use(source)}Label`
	end)
	label:Bind(folder, "Name")

	expect(folder.Name).toBe("PanelLabel")
	source:Set("Drawer")
	expect(folder.Name).toBe("DrawerLabel")
end)

it("keeps a binding while the instance is unparented and drops it once destroyed", function()
	local parent = Instance.new("Folder")
	local folder = Instance.new("Folder")
	local name = Value("Panel")
	name:Bind(folder, "Name")

	folder.Parent = parent
	fireEvent(folder, "AncestryChanged")
	folder.Parent = nil
	fireEvent(folder, "AncestryChanged")
	task.wait()

	name:Set("Drawer")
	expect(folder.Name).toBe("Drawer")

	-- A binding that outlived the instance would throw here by writing to it.
	destroyInstance(folder)
	name:Set("Ignored")
end)

it("warns and skips a value whose type does not match the property", function()
	local folder = Instance.new("Folder")
	folder.Name = "Folder"
	StateManager.AttachStateToObject(folder, {
		Value = function()
			return 1
		end,
		PropertyName = "Name",
	})

	expect(folder.Name).toBe("Folder")
	expect(takeWarns()[1]).toContain("expected type")
end)

it("rejects objects that cannot receive a state", function()
	expect(function()
		StateManager.AttachStateToObject({}, {
			Value = function()
				return 1
			end,
			PropertyName = "Value",
		})
	end).toThrow("Attempted to attach non-state")
end)

it("runs OnAttached callbacks each time the state is bound, until disconnected", function()
	local state = Value("Panel")
	local folder = Instance.new("Folder")
	local hits = 0
	local connection = state:OnAttached(function(attached)
		hits += 1
		expect(attached).toBe(folder)
	end)

	state:Bind(folder, "Name")
	expect(hits).toBe(1)
	expect(folder.Name).toBe("Panel")

	connection:Disconnect()
	state:Bind(folder, "Name")
	expect(hits).toBe(1)
end)

it("frees a bound state once nothing uses it", function()
	local alive = setmetatable({}, { __mode = "v" })

	local function bindAndDrop()
		alive.instanceState = Value("Panel")
		alive.instanceState:Bind(Instance.new("Folder"), "Name")

		alive.object = Seam.Spring(0, 20, 1)
		alive.objectState = Value(0) -- Already the target, because a moving spring stays alive
		alive.objectState:Bind(alive.object, "Target")
	end

	bindAndDrop()
	collectUnused()
	expect(alive.instanceState).toBeNil()
	expect(alive.objectState).toBeNil()
	expect(alive.object).toBeNil()
end)

it("keeps a bound state that only its sources and its instance know about", function()
	local folder, source = Instance.new("Folder"), Value("Panel")

	local function bind()
		Computed(function(use)
			return `{use(source)}Label`
		end):Bind(folder, "Name")
	end

	bind()
	collectUnused()
	source:Set("Drawer")
	expect(folder.Name).toBe("DrawerLabel")

	destroyInstance(folder)
	expect(source.Dependents[1].Dependents).toBeNil()
end)

it("still replaces a binding after unused memory is collected", function()
	local folder, name = Instance.new("Folder"), Value("Panel")

	for _ = 1, 3 do
		name:Bind(folder, "Name")
		collectUnused()
		expect(#name.Dependents).toBe(1)
	end
end)

it("leaves nothing on the state when a bound instance is destroyed", function()
	local name = Value("Panel")
	name:Bind(Instance.new("Folder"), "Name")

	local entries = #name.__SEAM_BUCKET.CleanupQueue
	for _ = 1, 10 do
		local folder = Instance.new("Folder")
		name:Bind(folder, "Name")
		destroyInstance(folder)
	end

	expect(#name.__SEAM_BUCKET.CleanupQueue).toBe(entries)
	expect(#name.Dependents).toBe(1)
end)

it("stops every binding when the state is destroyed", function()
	for _, state in { Value("Panel"), Seam.Spring("Panel", 20, 1) } do
		local first, second = Instance.new("Folder"), Instance.new("Folder")
		state:Bind(first, "Name")
		state:Bind(second, "Name")
		collectUnused()

		state:Destroy()
		expect(state.Dependents).toBeNil()
	end
end)
