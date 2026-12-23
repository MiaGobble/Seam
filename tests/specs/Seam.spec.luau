it("exports every public feature", function()
	local exports = {}
	for key in Seam do
		table.insert(exports, key)
	end
	table.sort(exports)

	expect(exports).toEqual({
		"And",
		"Attribute",
		"Batch",
		"Bezier",
		"Children",
		"Computed",
		"Configure",
		"Delay",
		"Derivative",
		"Destroyed",
		"Effect",
		"EventSequence",
		"FollowAttribute",
		"FollowProperty",
		"ForPairs",
		"GetValue",
		"Hold",
		"Immediate",
		"Inspect",
		"IsState",
		"Lerp",
		"Lifetime",
		"MapValues",
		"Match",
		"New",
		"Not",
		"OnAttributeChanged",
		"OnChanged",
		"OnEvent",
		"Or",
		"Randomizer",
		"Rendered",
		"Resource",
		"Scope",
		"Sequenced",
		"SetValue",
		"Spring",
		"Strip",
		"StyleSheet",
		"Tags",
		"Tween",
		"Value",
	})

	expect(typeof(Seam.StyleSheet.new)).toBe("function")
	expect(typeof(Seam.StyleSheet.group)).toBe("function")
	expect(typeof(Seam.Batch.Begin)).toBe("function")
	expect(typeof(Seam.Batch.End)).toBe("function")
	expect(typeof(Seam.Batch.Fire)).toBe("function")
end)
