local FollowProperty = Seam.FollowProperty
local Value = Seam.Value

it("writes property changes into a state", function()
	local folder = Instance.new("Folder")
	local name = Value(folder.Name)
	local binding = FollowProperty("Name")
	local disconnect = binding:Bind(folder, name)

	changeProperty(folder, "Name", "Panel")
	expect(name:Get()).toBe("Panel")

	disconnect()
	changeProperty(folder, "Name", "Later")
	expect(name:Get()).toBe("Panel")
end)

it("stops every object when the binding is destroyed", function()
	local folder = Instance.new("Folder")
	local name = Value("Folder")
	local binding = FollowProperty("Name")
	binding:Bind(folder, name)
	binding:Destroy()

	changeProperty(folder, "Name", "Gone")
	expect(name:Get()).toBe("Folder")
end)

it("does not write the state when the property already matches", function()
	local folder = Instance.new("Folder")
	local writes = 0
	local currentName = folder.Name
	local function getName()
		return currentName
	end
	local function setName(_, newValue)
		writes += 1
		currentName = newValue
	end
	local name = { Get = getName, Set = setName }
	FollowProperty("Name"):Bind(folder, name)

	changeProperty(folder, "Name", folder.Name)
	expect(writes).toBe(0)

	changeProperty(folder, "Name", "Panel")
	expect(writes).toBe(1)
	expect(name:Get()).toBe("Panel")
end)
