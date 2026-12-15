local Lifetime = Seam.Lifetime

it("destroys the instance after the given delay", function()
	local root = Instance.new("Folder")
	local folder = Instance.new("Folder")
	folder.Parent = root

	Lifetime(folder, 0)
	expect(folder.Parent).toBe(root)

	task.wait()
	task.wait()
	expect(folder.Parent).toBeNil()
end)
