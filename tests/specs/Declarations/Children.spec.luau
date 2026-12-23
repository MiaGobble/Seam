local Children = Seam.Children
local Value = Seam.Value
local Computed = Seam.Computed
local ForPairs = Seam.ForPairs

local function isDestroyed(instance)
	-- A destroyed instance can't be parented again
	return not pcall(function()
		instance.Parent = Instance.new("Folder")
	end)
end

it("parents a list or a single instance", function()
	local parent = Instance.new("Folder")
	local first = Instance.new("Part")
	local second = Instance.new("Part")

	local created = Children(parent, { first, second })
	expect(first.Parent).toBe(parent)
	expect(second.Parent).toBe(parent)
	expect(#created).toBe(2)

	local alone = Instance.new("Part")
	Children(parent, alone)
	expect(alone.Parent).toBe(parent)
end)

it("replaces computed children and cleans them up", function()
	local parent = Instance.new("Folder")
	local first = Instance.new("Part")
	local items = Value({ first })
	local children = Computed(function(use)
		return use(items)
	end)

	local handle = Children(parent, children)
	expect(first.Parent).toBe(parent)

	local second = Instance.new("Part")
	items:Set({ second })
	expect(second.Parent).toBe(parent)
	expect(first.Parent).toBeNil()

	handle.Destroy()
	local third = Instance.new("Part")
	items:Set({ third })
	expect(third.Parent).toBeNil()
end)

it("destroys active computed children when the parent is destroyed", function()
	local parent = Instance.new("Folder")
	local child = Instance.new("Part")
	local items = Value({ child })
	local children = Computed(function(use)
		return use(items)
	end)

	Children(parent, children)
	destroyInstance(parent)
	expect(child.Parent).toBeNil()
end)

it("rejects values that are not instances", function()
	local parent = Instance.new("Folder")

	expect(function()
		Children(parent, 1)
	end).toThrow("Invalid children type!")

	expect(function()
		Children(parent, { "child" })
	end).toThrow("Invalid child type!")
end)

it("unparents what a Value drops, so it can be put back", function()
	local parent = Instance.new("Folder")
	local first = Instance.new("Part")
	local second = Instance.new("Part")
	local child = Value(first)

	Children(parent, child)
	expect(first.Parent).toBe(parent)

	child:Set(second)
	expect(first.Parent).toBeNil()
	expect(second.Parent).toBe(parent)

	child:Set(first)
	expect(first.Parent).toBe(parent)
	expect(second.Parent).toBeNil()

	child:Set(nil)
	expect(first.Parent).toBeNil()
	expect(isDestroyed(first)).toBe(false)
end)

it("destroys what a Computed drops", function()
	local parent = Instance.new("Folder")
	local first = Instance.new("Part")
	local isShown = Value(true)

	Children(
		parent,
		Computed(function(use)
			return if use(isShown) then first else nil
		end)
	)
	expect(first.Parent).toBe(parent)

	isShown:Set(false)
	expect(first.Parent).toBeNil()
	expect(isDestroyed(first)).toBe(true)
end)

it("accepts nested tables", function()
	local parent = Instance.new("Folder")
	local first = Instance.new("Part")
	local second = Instance.new("Part")
	local third = Instance.new("Part")

	local created = Children(parent, { first, { second, { third } }, {} })
	expect(created).toEqual({ first, second, third })
	expect(third.Parent).toBe(parent)

	expect(function()
		Children(parent, { { 1 } })
	end).toThrow("Invalid child type!")
end)

it("accepts a mix of instances and states, each updating on its own", function()
	local parent = Instance.new("Folder")
	local static = Instance.new("Part")
	local held = Instance.new("Part")
	local value = Value(held)
	local names = Value({ "a", "b" })
	local runs = 0
	local mapped = ForPairs(names, function(_use, _index, name)
		runs += 1
		local label = Instance.new("Part")
		label.Name = name
		return label
	end)

	local handle = Children(parent, { static, { value }, mapped })
	expect(#parent:GetChildren()).toBe(4)
	local a = parent:FindFirstChild("a")

	names:Set({ "a", "c" })
	expect(#parent:GetChildren()).toBe(4)
	expect(parent:FindFirstChild("a")).toBe(a)
	expect(parent:FindFirstChild("b")).toBeNil()
	expect(runs).toBe(3)

	value:Set(nil)
	expect(held.Parent).toBeNil()
	expect(static.Parent).toBe(parent)

	-- Only what states show is cleaned up
	value:Set(held)
	handle.Destroy()
	handle.Destroy()
	expect(parent:GetChildren()).toEqual({ static })
	expect(isDestroyed(held)).toBe(false)
	expect(isDestroyed(a)).toBe(true)

	value:Set(Instance.new("Part"))
	names:Set({ "d" })
	expect(#parent:GetChildren()).toBe(1)
end)

it("keeps a nested state that is still in the new value", function()
	local parent = Instance.new("Folder")
	local first = Instance.new("Part")
	local kept = Computed(function()
		return first
	end)
	local dropped = Value(Instance.new("Part"))
	local items = Value({ kept, dropped })

	Children(parent, items)
	expect(#parent:GetChildren()).toBe(2)

	items:Set({ kept })
	expect(parent:GetChildren()).toEqual({ first })

	dropped:Set(Instance.new("Part"))
	expect(parent:GetChildren()).toEqual({ first })
end)

it("only destroys nested children when every state above them is a Computed", function()
	local parent = Instance.new("Folder")
	local first = Instance.new("Part")
	local second = Instance.new("Part")
	local third = Instance.new("Part")
	local isShown = Value(true)
	local fromComputed = Computed(function()
		return first
	end)
	local inValue = Value(Computed(function()
		return second
	end) :: any)
	local fromValue = Value(third)

	Children(parent, {
		inValue,
		Computed(function(use)
			return if use(isShown) then { fromComputed, fromValue } else nil
		end),
	})
	expect(#parent:GetChildren()).toBe(3)

	local computed = inValue:Get()
	inValue:Set(nil)
	expect(second.Parent).toBeNil()
	inValue:Set(computed)
	expect(second.Parent).toBe(parent)

	isShown:Set(false)
	expect(isDestroyed(first)).toBe(true)
	expect(third.Parent).toBeNil()
	expect(isDestroyed(third)).toBe(false)
end)

it("lets a child move between two states of one parent", function()
	local parent = Instance.new("Folder")
	local child = Instance.new("Part")
	local left = Value({ child } :: any)
	local right = Value({} :: any)

	Children(parent, { left, right })

	right:Set({ child })
	left:Set({})
	expect(child.Parent).toBe(parent)

	right:Set({})
	expect(child.Parent).toBeNil()
end)

it("leaves a dropped child alone if it was moved somewhere else", function()
	local parent = Instance.new("Folder")
	local other = Instance.new("Folder")
	local child = Instance.new("Part")
	local value = Value(child)

	Children(parent, value)
	child.Parent = other
	value:Set(nil)
	expect(child.Parent).toBe(other)
end)

it("stops updating once the parent is destroyed", function()
	local parent = Instance.new("Folder")
	local child = Instance.new("Part")
	local value = Value(child)

	Children(parent, value)
	destroyInstance(parent)
	expect(isDestroyed(child)).toBe(true)

	value:Set(Instance.new("Part"))
	expect(value.Dependents).toBeNil()
	expect(takeWarns()).toEqual({})
end)

it("works as an implicit child of New", function()
	local first = Instance.new("Part")
	local value = Value(first)
	local parent = Seam.New("Folder", { value, { Seam.New("Part", {}) } })

	expect(#parent:GetChildren()).toBe(2)
	value:Set(nil)
	expect(#parent:GetChildren()).toBe(1)
end)
