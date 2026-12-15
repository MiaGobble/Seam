local Configure = Seam.Configure
local Configuration = requirePath("Modules", "Configuration")

it("stores settings for Seam's internals to read", function()
	Configure({ TestSetting = 5 })

	expect(Configuration.Get("TestSetting")).toBe(5)
end)

it("keeps settings that a later call leaves out", function()
	Configure({ FirstTestSetting = "a", SecondTestSetting = "b" })
	Configure({ SecondTestSetting = "c" })

	expect(Configuration.Get("FirstTestSetting")).toBe("a")
	expect(Configuration.Get("SecondTestSetting")).toBe("c")
end)
