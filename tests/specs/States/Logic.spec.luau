local Not = Seam.Not
local And = Seam.And
local Or = Seam.Or
local Value = Seam.Value

it("Not gives the opposite, always as a boolean", function()
	local source = Value(nil :: any)
	local isMissing = Not(source)

	expect(Seam.IsState(isMissing)).toBe(true)
	expect(isMissing:Get()).toBe(true)

	source:Set(0) -- Only false and nil are falsy
	expect(isMissing:Get()).toBe(false)

	source:Set(nil)
	expect(isMissing:Get()).toBe(true)
end)

it("And and Or match Luau for every pair, always as a boolean", function()
	local inputs = table.pack(true, false, nil, 0, "")

	for first = 1, inputs.n do
		for second = 1, inputs.n do
			local a, b = inputs[first], inputs[second]

			expect(And(a, b):Get()).toBe(if a and b then true else false)
			expect(Or(a, b):Get()).toBe(if a or b then true else false)
		end
	end

	expect(And():Get()).toBe(true)
	expect(Or():Get()).toBe(false)
	expect(And(true, nil):Get()).toBe(false)
	expect(Or(nil, nil, true):Get()).toBe(true)
end)

it("updates when any input that matters changes", function()
	local a, b, c = Value(true), Value(true), Value(false)
	local all = And(a, b, c)
	local any = Or(a, b, c)
	local seen = {}

	Seam.Effect(function(use)
		table.insert(seen, `{use(all)} {use(any)}`)
	end)

	c:Set(true)
	a:Set(false)
	b:Set(false)
	c:Set(false)
	b:Set(true)
	expect(seen).toEqual({ "false true", "true true", "false true", "false false", "false true" })
end)

it("only follows the inputs up to the one that decides", function()
	local first = Value(false)
	local second = Value(true)
	local all = And(first, second)

	Seam.OnChanged(all, function() end)
	expect(all:Get()).toBe(false)
	expect(second.Dependents).toBeNil()

	first:Set(true)
	expect(all:Get()).toBe(true)
	expect(#second.Dependents).toBe(1)
end)

it("nests, and stops when its scope is destroyed", function()
	local scope = Seam.Scope(Seam)
	local isOwned = Value(true)
	local isEquipped = Value(false)
	local canEquip = scope:And(isOwned, scope:Not(isEquipped), scope:Or(false, isOwned))
	local label = scope:New("TextLabel", { Visible = canEquip })

	expect(label.Visible).toBe(true)
	isEquipped:Set(true)
	expect(label.Visible).toBe(false)

	scope:Destroy()
	expect(isOwned.Dependents).toBeNil()
	expect(isEquipped.Dependents).toBeNil()
end)
