local OnAttributeChanged = Seam.OnAttributeChanged

it("runs while the attribute changes and stops after destroy", function()
	local folder = Instance.new("Folder")
	local seen = {}
	local binding = OnAttributeChanged("Role")
	binding:Bind(folder, function()
		table.insert(seen, folder:GetAttribute("Role"))
	end)

	setAttribute(folder, "Role", "admin")
	expect(seen).toEqual({ "admin" })

	binding:Destroy()
	setAttribute(folder, "Role", "guest")
	expect(seen).toEqual({ "admin" })
end)

it("replaces the previous callback for the same instance", function()
	local folder = Instance.new("Folder")
	local seen = {}
	local binding = OnAttributeChanged("Role")

	binding:Bind(folder, function()
		table.insert(seen, "first")
	end)
	binding:Bind(folder, function()
		table.insert(seen, "second")
	end)

	setAttribute(folder, "Role", "admin")
	expect(seen).toEqual({ "second" })
end)
