local MapValues = Seam.MapValues
local Value = Seam.Value

it("makes a separate value for each entry", function()
	local source = { Health = 100, Name = "Mia", IsAlive = false }
	local stats = MapValues(source)

	expect(stats.Health:Get()).toBe(100)
	expect(stats.Name:Get()).toBe("Mia")
	expect(stats.IsAlive:Get()).toBe(false)

	local changes = 0
	Seam.OnChanged(stats.Name, function()
		changes += 1
	end)

	stats.Health:Set(50)
	expect(stats.Health:Get()).toBe(50)
	expect(changes).toBe(0)
	expect(source).toEqual({ Health = 100, Name = "Mia", IsAlive = false })
end)

it("keeps the order of an array", function()
	local values = MapValues({ "a", "b", "c" })

	expect(#values).toBe(3)
	for index, name in { "a", "b", "c" } do
		expect(values[index]:Get()).toBe(name)
	end
end)

it("keeps entries that are already states, and makes one value from a nested table", function()
	local coins = Value(5)
	local mapped = MapValues({ Coins = coins, Items = { "Sword" } } :: any)

	expect(mapped.Coins).toBe(coins)
	expect(mapped.Items:Get()).toEqual({ "Sword" })
end)

it("rejects a state, and anything that isn't a table", function()
	expect(function()
		MapValues(Value({ 1 }) :: any)
	end).toThrow("needs a plain table, got a state")

	expect(function()
		MapValues(5 :: any)
	end).toThrow("needs a table to work, got number")
end)

it("is cleaned up by its scope, except for states it was given", function()
	local scope = Seam.Scope(Seam)
	local coins = Value(5)
	local stats = scope:MapValues({ Health = 100, Coins = coins } :: any)
	local health = Instance.new("NumberValue")
	local money = Instance.new("NumberValue")

	Seam.New(health, { Value = stats.Health })
	Seam.New(money, { Value = stats.Coins })
	expect(health.Value).toBe(100)

	scope:Destroy()
	stats.Health:Set(50)
	coins:Set(6)
	expect(health.Value).toBe(100)
	expect(money.Value).toBe(6)
	expect(takeWarns()).toEqual({})
end)

it("belongs to the inner scope that made it", function()
	local scope = Seam.Scope({ MapValues = Seam.MapValues })
	local inner = scope:InnerScope()
	local mapped = inner:MapValues({ 1 })
	local target = Instance.new("NumberValue")

	Seam.New(target, { Value = mapped[1] })
	inner:Destroy()
	mapped[1]:Set(2)
	expect(target.Value).toBe(1)

	scope:Destroy()
end)
