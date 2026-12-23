local CreateBinding = requirePath("Modules", "CreateBinding")
local Attribute = Seam.Attribute
local FollowProperty = Seam.FollowProperty
local OnAttributeChanged = Seam.OnAttributeChanged
local OnEvent = Seam.OnEvent
local Value = Seam.Value

local function createRecorder()
	local stopped = {}
	local binding = CreateBinding("Recorder", function(bucket, _, value)
		bucket:Add(function()
			table.insert(stopped, value)
		end)

		return `bound {value}`
	end)

	return binding, stopped
end

-- Luau cannot force a collection, so this allocates until an unused table is gone
local function collectUnused()
	local canary = setmetatable({ {} }, { __mode = "v" })

	while canary[1] ~= nil do
		table.create(1000)
	end
end

it("can be used as a key in New, and returns what connect returns", function()
	local seen = nil
	local binding = CreateBinding("Recorder", function(_, object, value)
		seen = { object, value }
	end)
	local folder = Seam.New("Folder", { [binding] = "value" })

	expect(seen[1]).toBe(folder)
	expect(seen[2]).toBe("value")

	local recorder = createRecorder()
	expect(recorder:Bind(folder, "a")).toBe("bound a")
end)

it("stops the previous bind of the same instance only", function()
	local binding, stopped = createRecorder()
	local first = Instance.new("Folder")
	local second = Instance.new("Folder")

	binding:Bind(first, "a")
	binding:Bind(second, "b")
	expect(stopped).toEqual({})

	binding:Bind(first, "c")
	expect(stopped).toEqual({ "a" })
end)

it("stops every instance once on destroy, and can be bound again", function()
	local binding, stopped = createRecorder()

	binding:Bind(Instance.new("Folder"), "a")
	binding:Bind(Instance.new("Folder"), "b")
	binding:Destroy()
	binding:Destroy()
	table.sort(stopped)
	expect(stopped).toEqual({ "a", "b" })

	binding:Bind(Instance.new("Folder"), "c")
	binding:Destroy()
	expect(stopped).toEqual({ "a", "b", "c" })
end)

it("an old bind's cleanup leaves the newer bind running", function()
	local folder = Instance.new("Folder")
	local name = Value("Folder")
	local binding = FollowProperty("Name")
	local stopOld = binding:Bind(folder, name)

	binding:Bind(folder, name)
	stopOld()
	changeProperty(folder, "Name", "Panel")
	expect(name:Get()).toBe("Panel")
end)

it("runs a Destroying callback connected through OnEvent", function()
	local folder = Instance.new("Folder")
	local hits = 0

	OnEvent("Destroying"):Bind(folder, function()
		hits += 1
	end)
	destroyInstance(folder)
	expect(hits).toBe(1)
end)

it("stops listening to the state when the instance is destroyed", function()
	local folder = Instance.new("Folder")
	local role = Value("admin")

	Seam.New(folder, { [Attribute("Role")] = role })
	collectUnused() -- New dropped the binding, so only the Destroying connection is left to clean up
	expect(#role.Dependents).toBe(1)

	destroyInstance(folder)
	expect(role.Dependents).toBeNil()
end)

it("leaves the attribute at its last value on destroy", function()
	local folder = Instance.new("Folder")
	local role = Value("admin")
	local binding = Attribute("Role")

	binding:Bind(folder, role)
	binding:Destroy()
	role:Set("guest")
	expect(folder:GetAttribute("Role")).toBe("admin")
end)

it("disconnects OnAttributeChanged when its style sheet is unapplied", function()
	local folder = Instance.new("Folder")
	local sheet = Seam.StyleSheet.new()
	local hits = 0

	sheet:Style("Folder")({
		[OnAttributeChanged("Role")] = function()
			hits += 1
		end,
	})
	sheet:Apply(folder)
	setAttribute(folder, "Role", "admin")
	expect(hits).toBe(1)

	sheet:Unapply(folder)
	setAttribute(folder, "Role", "guest")
	expect(hits).toBe(1)
end)
