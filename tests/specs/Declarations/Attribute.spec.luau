local Attribute = Seam.Attribute
local Value = Seam.Value

it("sets a constant attribute and can restore the previous one", function()
	local folder = Instance.new("Folder")
	folder:SetAttribute("Role", "old")

	local restore = Attribute("Role"):Bind(folder, "admin")
	expect(folder:GetAttribute("Role")).toBe("admin")

	restore()
	expect(folder:GetAttribute("Role")).toBe("old")
end)

it("follows a state until the binding or instance is destroyed", function()
	local folder = Instance.new("Folder")
	local role = Value("admin")
	local binding = Attribute("Role")
	local restore = binding:Bind(folder, role)

	expect(folder:GetAttribute("Role")).toBe("admin")
	role:Set("mod")
	expect(folder:GetAttribute("Role")).toBe("mod")

	restore()
	role:Set("guest")
	expect(folder:GetAttribute("Role")).toBeNil()

	binding:Bind(folder, role)
	destroyInstance(folder)
	role:Set("again")
end)
