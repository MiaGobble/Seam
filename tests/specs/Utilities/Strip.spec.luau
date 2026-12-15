local Strip = Seam.Strip

it("returns a copy without the stripped keys", function()
	local properties = { Text = "Play", Size = 10, OnClick = print }
	local stripped = Strip(properties, { "OnClick", "Size" })

	expect(stripped).toEqual({ Text = "Play" })
end)

it("leaves the original table alone", function()
	local properties = { Text = "Play", OnClick = print }
	local stripped = Strip(properties, { "OnClick" })

	expect(stripped == properties).toBe(false)
	expect(properties.OnClick).toBe(print)
end)

it("ignores keys that are not there", function()
	expect(Strip({ Text = "Play" }, { "Missing" })).toEqual({ Text = "Play" })
	expect(Strip({ Text = "Play" }, {})).toEqual({ Text = "Play" })
end)
