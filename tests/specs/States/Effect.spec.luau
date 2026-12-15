local Value = Seam.Value
local Effect = Seam.Effect
local Scope = Seam.Scope
local IsState = Seam.IsState

it("runs immediately and again when a dependency changes", function()
	local health = Value(1)
	local seen = nil
	local runs = 0
	local effect = Effect(function(use)
		runs += 1
		seen = use(health)
	end)

	expect(runs).toBe(1)
	expect(seen).toBe(1)
	expect(IsState(effect)).toBe(false)

	health:Set(4)
	expect(runs).toBe(2)
	expect(seen).toBe(4)
end)

it("drops a dependency that the callback no longer reads", function()
	local choice = Value(true)
	local first = Value(1)
	local second = Value(10)
	local seen = nil
	local runs = 0
	Effect(function(use)
		runs += 1

		if use(choice) then
			seen = use(first)
			return
		end

		seen = use(second)
	end)

	expect(seen).toBe(1)
	choice:Set(false)
	expect(runs).toBe(2)
	expect(seen).toBe(10)

	first:Set(5)
	expect(runs).toBe(2)
	expect(seen).toBe(10)

	second:Set(7)
	expect(runs).toBe(3)
	expect(seen).toBe(7)
end)

it("stops running after destroy", function()
	local health = Value(1)
	local runs = 0
	local effect = Effect(function(use)
		runs += 1
		use(health)
	end)

	effect:Destroy()
	health:Set(2)
	expect(runs).toBe(1)
end)

it("is destroyed with its scope", function()
	local health = Value(1)
	local runs = 0
	local scope = Scope({
		Effect = Effect,
	})

	scope:Effect(function(use)
		runs += 1
		use(health)
	end)

	expect(runs).toBe(1)
	scope:Destroy()
	health:Set(2)
	expect(runs).toBe(1)
end)
