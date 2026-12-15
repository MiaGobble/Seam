local Inspect = Seam.Inspect
local Value = Seam.Value

it("requires a debug name", function()
	expect(function()
		Inspect(Value(1), nil)
	end).toThrow("Expected DebugName, got nil")
end)

it("prints the new value and stops after disconnect", function()
	local state = Value(1)
	local connection = Inspect(state, "Health")

	state:Set(4)

	local prints = takePrints()
	expect(prints[#prints]).toContain("SEAM_Health = 4")

	connection:Disconnect()
	state:Set(9)

	local later = takePrints()
	expect(#later).toBe(#prints)
end)
