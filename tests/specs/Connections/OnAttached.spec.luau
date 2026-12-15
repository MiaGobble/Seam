local OnAttached = Seam.OnAttached
local Value = Seam.Value

it("fires when a state is attached and can be disconnected", function()
	local state = Value("Panel")
	local folder = Instance.new("Folder")
	local hits = 0
	local connection = OnAttached(state, function(attached)
		hits += 1
		expect(attached).toBe(folder)
	end)

	state:Bind(folder, "Name")
	step(0)
	expect(hits).toBe(1)
	expect(folder.Name).toBe("Panel")

	state:Set("Drawer")
	step(0)
	expect(folder.Name).toBe("Drawer")

	connection:Disconnect()
	state:Bind(folder, "Name")
	expect(hits).toBe(1)
end)
