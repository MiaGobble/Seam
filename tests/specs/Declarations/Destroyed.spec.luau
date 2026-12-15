local Destroyed = Seam.Destroyed

it("runs the callback once when the instance is destroyed", function()
	local folder = Instance.new("Folder")
	local hits = 0
	Destroyed(folder, function()
		hits += 1
	end)

	destroyInstance(folder)
	expect(hits).toBe(1)
end)
