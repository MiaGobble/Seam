local New = Seam.New
local Children = Seam.Children
local Value = Seam.Value
local Attribute = Seam.Attribute
local Tags = Seam.Tags

it("constructs an instance and assigns properties", function()
	local name = Value("Panel")
	local child = Instance.new("Part")
	local folder = New("Folder", {
		Name = name,
		[Children] = { child },
		[Attribute("Role")] = "admin",
		[Tags] = { "Widget" },
	})

	expect(folder.ClassName).toBe("Folder")
	expect(folder.Name).toBe("Panel")
	expect(child.Parent).toBe(folder)
	expect(folder:GetAttribute("Role")).toBe("admin")
	expect(folder:HasTag("Widget")).toBe(true)

	name:Set("Drawer")
	step(0)
	expect(folder.Name).toBe("Drawer")
end)

it("parents numeric children and hydrates an existing instance", function()
	local child = Instance.new("Folder")
	local parent = New("Folder", { child })
	expect(child.Parent).toBe(parent)

	local existing = Instance.new("Folder")
	local hydrated = New(existing, { Name = "Hydrated" })
	expect(hydrated).toBe(existing)
	expect(hydrated.Name).toBe("Hydrated")
end)

it("rejects invalid classes, indexes, and property values", function()
	expect(function()
		New(1, {})
	end).toThrow("Invalid class type!")

	expect(function()
		New("Folder", { Name = {} })
	end).toThrow("Invalid property type!")

	expect(function()
		New("Folder", { [{}] = 1 })
	end).toThrow("invalid index type")
end)

it("warns when a state type does not match the property", function()
	local amount = Value(1)
	New("Folder", { Name = amount })

	expect(takeWarns()[1]).toContain("expected type")
end)

it("rejects a constructor that is not a property key", function()
	expect(function()
		Seam.New("Folder", { [Seam.Value] = 1 })
	end).toThrow("invalid index type")
end)
