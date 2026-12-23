local Scope = Seam.Scope
local Value = Seam.Value
local Computed = Seam.Computed
local New = Seam.New

it("cleans every inner scope and keeps its other objects", function()
	local scope = Scope({})
	local innerCleanups = 0
	local ownCleanups = 0

	scope:AddObject(function()
		ownCleanups += 1
	end)

	for _ = 1, 4 do
		local inner = scope:InnerScope()

		inner:AddObject(function()
			innerCleanups += 1
		end)
	end

	scope:AddObject(function()
		ownCleanups += 1
	end)

	scope:CleanInnerScopes()
	task.wait()
	expect(innerCleanups).toBe(4)
	expect(ownCleanups).toBe(0)

	scope:Destroy()
	task.wait()
	expect(ownCleanups).toBe(2)
end)

it("constructs scoped values and destroys them with the scope", function()
	local destroyed = 0
	local scope = Scope({
		Value = Value,
		Computed = Computed,
		Track = function()
			return {
				Destroy = function()
					destroyed += 1
				end,
			}
		end,
	})

	local amount = scope:Value(2)
	local doubled = scope:Computed(function(use)
		return use(amount) + 1
	end)
	scope:Track()

	expect(doubled:Get()).toBe(3)
	amount:Set(5)
	expect(doubled:Get()).toBe(6)

	scope:Destroy()
	expect(destroyed).toBe(1)

	local warns = takeWarns()
	expect(#warns > 0).toBe(false)
	scope:Destroy()
	expect(takeWarns()[#takeWarns()]).toContain("already destroyed")
end)

it("passes the scope to plain functions and to New", function()
	local seen = nil
	local function Widget(innerScope, properties)
		return innerScope:New("Folder", {
			Name = properties.Text,
		})
	end

	local scope = Scope({
		New = New,
		Mark = function(innerScope)
			seen = innerScope
		end,
	})

	scope:Mark()
	expect(seen).toBe(scope)

	local folder = Widget(scope, { Text = "Panel" })
	expect(folder.Name).toBe("Panel")

	local root = Instance.new("Folder")
	folder.Parent = root
	scope:Destroy()
	expect(folder.Parent).toBeNil()
end)

it("nests inner scopes and can forget an object before cleanup", function()
	local hits = 0
	local function marker()
		return function()
			hits += 1
		end
	end

	local scope = Scope({
		Marker = marker,
	})
	local inner = scope:InnerScope()
	local kept = marker()
	local removed = marker()

	inner:Marker()
	scope:AddObject(kept)
	scope:AddObject(removed)
	scope:RemoveObject(removed)
	inner:Destroy()
	expect(hits).toBe(1)

	scope:Destroy()
	expect(hits).toBe(2)
	removed()
	expect(hits).toBe(3)
end)

it("looks up parent objects from an inner scope without copying them", function()
	local calls = {}
	local function parentMarker()
		table.insert(calls, "parent")
	end
	local function innerMarker()
		table.insert(calls, "inner")
	end
	local function shared()
		table.insert(calls, "shared")
	end

	local scope = Scope({
		Marker = parentMarker,
		Shared = shared,
	})
	local overrides = { Marker = innerMarker }
	local inner = scope:InnerScope(overrides)
	local deeper = inner:InnerScope()

	inner:Marker()
	inner:Shared()
	deeper:Marker()
	deeper:Shared()
	expect(table.concat(calls, ",")).toBe("inner,shared,inner,shared")

	expect(rawget(inner.ScopedObjects, "Shared")).toBeNil()
	expect(overrides.Shared).toBeNil()

	scope.ScopedObjects.Added = shared
	deeper:Added()
	expect(calls[#calls]).toBe("shared")
	expect(#calls).toBe(5)
end)

it("rejects objects that cannot be scoped", function()
	local scope = Scope({
		Children = Seam.Children,
		Batch = Seam.Batch,
	})

	expect(function()
		return scope.Children
	end).toThrow("not a valid scopable Seam object")

	expect(function()
		return scope.Batch
	end).toThrow("not a valid scopable Seam object")

	scope:Destroy()
	expect(scope.Value).toBeNil()
	expect(takeWarns()[1]).toContain("already destroyed")
end)

it("calls constructors kept under another name", function()
	local scope = Scope({
		Make = Seam.New,
		Map = Seam.ForPairs,
		Value = Value,
	})
	local source = Value({ "A" })
	local entryValue = nil

	local folder = scope:Make("Folder", { Name = "Panel" })
	expect(folder.Name).toBe("Panel")

	scope
		:Map(source, function(_, _, name, entryScope)
			entryValue = entryScope:Value(name)
			return name
		end)
		:Get()
	expect(entryValue:Get()).toBe("A")
end)

it("passes the scope first to a component, from an inner scope and under a built-in's name", function()
	local seen = {}
	local function Button(innerScope, properties)
		table.insert(seen, { innerScope, properties.Text })
		return innerScope:New("Folder", { Name = properties.Text })
	end

	local scope = Scope(Seam):InnerScope({ Button = Button, Value = Button })
	local inner = scope:InnerScope()

	expect(inner:Button({ Text = "Play" }).Name).toBe("Play")
	expect(inner:Value({ Text = "Quit" }).Name).toBe("Quit")
	expect(seen[1][1]).toBe(inner)
	expect(seen[2][1]).toBe(inner)
end)

it("passes the scope last to a replaced New or ForPairs", function()
	local received = {}
	local scope = Scope({
		New = function(...)
			received.New = table.pack(...)
		end,
		ForPairs = function(...)
			received.ForPairs = table.pack(...)
		end,
	})
	local properties = {}

	scope:New("Frame", properties)
	expect(received.New.n).toBe(3)
	expect(received.New[1]).toBe("Frame")
	expect(received.New[2]).toBe(properties)
	expect(received.New[3]).toBe(scope)

	scope:ForPairs("Tracked", "Callback")
	expect(received.ForPairs.n).toBe(4)
	expect(received.ForPairs[2]).toBe("Callback")
	expect(received.ForPairs[3]).toBeNil()
	expect(received.ForPairs[4]).toBe(scope)
end)

it("refuses constructors that cannot be scoped", function()
	local scope = Scope(Seam)

	expect(function()
		return scope.Children
	end).toThrow("Children is not a valid scopable Seam object")
	expect(function()
		return scope.Batch
	end).toThrow("Batch is not a valid scopable Seam object")
end)

it("owns a scope made through it", function()
	local scope = Scope(Seam)
	local other = scope:Scope({ Value = Value })
	local cleaned = false

	expect(other:Value(3):Get()).toBe(3)
	other:AddObject(function()
		cleaned = true
	end)
	scope:Destroy()
	expect(cleaned).toBe(true)
end)
