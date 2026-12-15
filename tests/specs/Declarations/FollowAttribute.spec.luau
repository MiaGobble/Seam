local FollowAttribute = Seam.FollowAttribute
local Value = Seam.Value

it("writes attribute changes into a state", function()
	local folder = Instance.new("Folder")
	local role = Value(nil)
	local disconnect = FollowAttribute("Role"):Bind(folder, role)

	setAttribute(folder, "Role", "admin")
	expect(role:Get()).toBe("admin")

	disconnect()
	setAttribute(folder, "Role", "guest")
	expect(role:Get()).toBe("admin")
end)

it("disconnects when the instance is destroying", function()
	local folder = Instance.new("Folder")
	local role = Value("old")
	FollowAttribute("Role"):Bind(folder, role)

	fireEvent(folder, "Destroying")
	setAttribute(folder, "Role", "guest")
	expect(role:Get()).toBe("old")
end)

it("does not write the state when the attribute already matches", function()
	local folder = Instance.new("Folder")
	local writes = 0
	local currentRole = "admin"
	local function getRole()
		return currentRole
	end
	local function setRole(_, newValue)
		writes += 1
		currentRole = newValue
	end
	local role = { Get = getRole, Set = setRole }

	folder:SetAttribute("Role", "admin")
	FollowAttribute("Role"):Bind(folder, role)

	setAttribute(folder, "Role", "admin")
	expect(writes).toBe(0)

	setAttribute(folder, "Role", "guest")
	expect(writes).toBe(1)
	expect(role:Get()).toBe("guest")
end)
