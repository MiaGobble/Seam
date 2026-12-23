local Match = Seam.Match
local Value = Seam.Value

it("gives the value for the source's key", function()
	local status = Value("Idle")
	local match = Match(status, { Idle = 1, Ready = 2 })

	expect(Seam.IsState(match)).toBe(true)
	expect(match:Get()).toBe(1)

	status:Set("Ready")
	expect(match:Get()).toBe(2)

	status:Set("Missing")
	expect(match:Get()).toBeNil()

	status:Set(nil)
	expect(match:Get()).toBeNil()
end)

it("works with booleans as keys and values", function()
	local isOpen = Value(true)
	local match = Match(isOpen, { [true] = false, [false] = "closed" })

	expect(match:Get()).toBe(false)
	isOpen:Set(false)
	expect(match:Get()).toBe("closed")
end)

it("only follows the state it is showing", function()
	local key = Value("a")
	local a = Value(1)
	local b = Value(10)
	local match = Match(key, { a = a, b = b })
	local seen = {}

	Seam.Effect(function(use)
		table.insert(seen, use(match))
	end)

	b:Set(11)
	a:Set(2)
	key:Set("b")
	a:Set(3)
	b:Set(12)
	expect(seen).toEqual({ 1, 2, 11, 12 })
	expect(a.Dependents).toBeNil()
end)

it("follows its conditions when they are a state", function()
	local conditions = Value({ a = 1 })
	local match = Match("a", conditions)

	expect(match:Get()).toBe(1)
	conditions:Set({ a = 2 })
	expect(match:Get()).toBe(2)
end)

it("switches children without destroying them", function()
	local parent = Instance.new("Folder")
	local home = Instance.new("Part")
	local shop = Instance.new("Part")
	local page = Value("Home")

	Seam.Children(parent, Match(page, { Home = home, Shop = shop }))
	expect(parent:GetChildren()).toEqual({ home })

	page:Set("Shop")
	expect(parent:GetChildren()).toEqual({ shop })

	page:Set("Home")
	expect(parent:GetChildren()).toEqual({ home })
end)

it("stops when its scope is destroyed", function()
	local scope = Seam.Scope(Seam)
	local key = Value("a")
	local match = scope:Match(key, { a = 1 })

	expect(match:Get()).toBe(1)
	Seam.OnChanged(match, function() end)
	scope:Destroy()
	expect(key.Dependents).toBeNil()
end)
