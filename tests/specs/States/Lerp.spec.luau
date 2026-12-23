local Lerp = Seam.Lerp
local Value = Seam.Value

it("blends between min and max, without clamping", function()
	local alpha = Value(0)
	local lerp = Lerp(alpha, 10, 20)

	expect(Seam.IsState(lerp)).toBe(true)
	expect(lerp:Get()).toBe(10)

	alpha:Set(0.25)
	expect(lerp:Get()).toBe(12.5)

	alpha:Set(1)
	expect(lerp:Get()).toBe(20)

	alpha:Set(1.5)
	expect(lerp:Get()).toBe(25)

	alpha:Set(-0.5)
	expect(lerp:Get()).toBe(5)
end)

it("follows min and max when they are states", function()
	local min = Value(0)
	local max = Value(10)
	local lerp = Lerp(0.5, min, max)

	expect(lerp:Get()).toBe(5)
	min:Set(10)
	expect(lerp:Get()).toBe(10)
	max:Set(30)
	expect(lerp:Get()).toBe(20)
end)

it("blends Roblox types, and is exact at both ends", function()
	local alpha = Value(0.5)
	local size = Lerp(alpha, UDim2.fromOffset(0, 10), UDim2.new(1, 0, 0, 30))
	expect(size:Get()).toBe(UDim2.new(0.5, 0, 0, 20))

	local red = Color3.fromRGB(255, 0, 0)
	local blue = Color3.fromRGB(0, 0, 255)
	local color = Lerp(alpha, red, blue)
	expect(typeof(color:Get())).toBe("Color3")

	alpha:Set(0)
	expect(color:Get()).toBe(red)
	alpha:Set(1)
	expect(color:Get()).toBe(blue)
end)

it("blends CFrames that turn in opposite directions", function()
	local left = CFrame.Angles(0, math.rad(90), 0)
	local right = CFrame.Angles(0, math.rad(-90), 0) + Vector3.new(4, 0, 0)
	local middle = Lerp(0.25, left, right):Get()
	local _, angle = middle:ToAxisAngle()

	expect(middle.X).toBeCloseTo(1, 4)
	expect(angle == angle).toBe(true) -- Not NaN
end)

it("switches halfway for types that can't be blended", function()
	local alpha = Value(0.49)
	local lerp = Lerp(alpha, "closed", "open")

	expect(lerp:Get()).toBe("closed")
	alpha:Set(0.5)
	expect(lerp:Get()).toBe("open")
end)

it("rejects a state that isn't a number, and ends of different types", function()
	expect(function()
		return Lerp(Value("half"), 0, 1):Get()
	end).toThrow("Lerp needs a number state")

	expect(function()
		return Lerp(0.5, 0, "1"):Get()
	end).toThrow("must be the same type")
end)

it("drives a property, and stops when its scope is destroyed", function()
	local scope = Seam.Scope(Seam)
	local alpha = Value(0)
	local part = scope:New("Part", { Transparency = scope:Lerp(alpha, 0, 1) })

	alpha:Set(0.5)
	expect(part.Transparency).toBe(0.5)

	scope:Destroy()
	expect(alpha.Dependents).toBeNil()
end)
