local Descriptions = requirePath("Modules", "Descriptions")

local FORBIDDEN = {
	"Attribute",
	"Batch",
	"Children",
	"Configure",
	"Destroyed",
	"FollowAttribute",
	"FollowProperty",
	"GetValue",
	"Immediate",
	"IsState",
	"Lifetime",
	"SetValue",
	"Strip",
	"StyleSheet",
	"Tags",
}

local PROPERTY_KEYS = { "Children", "Destroyed", "Lifetime", "OnChanged", "StyleSheet", "Tags" }

it("describes every export, so a scope never mistakes one for a component", function()
	for name, export in Seam do
		local description = Descriptions.Get(export)

		if description == nil then
			error(`{name} has no description`)
		end

		local expected = if table.find(FORBIDDEN, name) then "Forbidden" else "Allowed"

		if description.Scoping ~= expected then
			error(`{name} should be {expected}, got {description.Scoping}`)
		end

		if Descriptions.IsPropertyKey(export) ~= (table.find(PROPERTY_KEYS, name) ~= nil) then
			error(`{name} has the wrong IsPropertyKey`)
		end
	end
end)

it("treats keys made at runtime as property keys, and anything undescribed as neither", function()
	expect(Descriptions.IsPropertyKey(Seam.OnEvent("Activated"))).toBe(true)
	expect(Descriptions.IsPropertyKey(Seam.Attribute("Health"))).toBe(true)
	expect(Descriptions.IsPropertyKey(Seam.StyleSheet.group({}))).toBe(true)
	expect(Descriptions.IsPropertyKey("Name")).toBe(false)
	expect(Descriptions.IsPropertyKey(function() end)).toBe(false)
	expect(Descriptions.Get(function() end)).toBeNil()
end)
