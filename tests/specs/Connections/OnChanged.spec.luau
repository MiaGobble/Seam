local OnChanged = Seam.OnChanged
local Value = Seam.Value

it("reports state changes", function()
	local state = Value(1)
	local seen = {}
	local connection = OnChanged(state, function(propertyName, value)
		table.insert(seen, { propertyName, value })
	end)

	state:Set(4)
	expect(seen).toEqual({ { "Value", 4 } })

	connection:Disconnect()
	state:Set(5)
	expect(#seen).toBe(1)
end)

it("does not run again when the callback writes the same state", function()
	local state = Value(0)
	local runs = 0
	OnChanged(state, function()
		runs += 1

		if state:Get() < 3 then
			state:Set(state:Get() + 1)
		end
	end)

	state:Set(1)
	expect(runs).toBe(1)
	expect(state:Get()).toBe(2)
end)

it("reports instance property changes", function()
	local folder = Instance.new("Folder")
	local seen = nil
	OnChanged(folder, function(propertyName, value)
		seen = { propertyName, value }
	end)

	changeProperty(folder, "Name", "Panel")
	expect(seen).toEqual({ "Name", "Panel" })
end)
