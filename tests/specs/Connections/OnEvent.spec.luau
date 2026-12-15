local OnEvent = Seam.OnEvent

it("connects a callback and replaces an older connection", function()
	local button = Instance.new("TextButton")
	local hits = {}
	local binding = OnEvent("MouseButton1Click")

	binding:Bind(button, function(input)
		table.insert(hits, input)
	end)
	local connection = binding:Bind(button, function(input)
		table.insert(hits, `second:{input}`)
	end)

	fireEvent(button, "MouseButton1Click", "click")
	expect(hits).toEqual({ "second:click" })

	connection:Disconnect()
	fireEvent(button, "MouseButton1Click", "again")
	expect(hits).toEqual({ "second:click" })

	binding:Bind(button, function()
		table.insert(hits, "third")
	end)
	binding:Destroy()
	fireEvent(button, "MouseButton1Click", "after")
	expect(hits).toEqual({ "second:click" })
end)
