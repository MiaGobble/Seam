return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam
	local Instance = context.Instance

	local FollowAttribute = Seam.FollowAttribute
	local Value = Seam.Value

	describe("FollowAttribute", function()
		it("writes attribute changes into a state", function()
			local folder = Instance.new("Folder")
			local role = Value(nil)
			local disconnect = FollowAttribute("Role"):Bind(folder, role)

			context.setAttribute(folder, "Role", "admin")
			expect(role.Value).toBe("admin")

			disconnect()
			context.setAttribute(folder, "Role", "guest")
			expect(role.Value).toBe("admin")
			role:Destroy()
		end)

		it("disconnects when the instance is destroying", function()
			local folder = Instance.new("Folder")
			local role = Value("old")
			FollowAttribute("Role"):Bind(folder, role)

			context.fireEvent(folder, "Destroying")
			context.setAttribute(folder, "Role", "guest")
			expect(role.Value).toBe("old")
			role:Destroy()
		end)

		it("does not write the state when the attribute already matches", function()
			local folder = Instance.new("Folder")
			local writes = 0
			local currentRole = "admin"
			local role = setmetatable({}, {
				__index = function(_, index)
					if index == "Value" then
						return currentRole
					end
				end,
				__newindex = function(_, index, newValue)
					if index == "Value" then
						writes += 1
						currentRole = newValue
					end
				end,
			})

			folder:SetAttribute("Role", "admin")
			local disconnect = FollowAttribute("Role"):Bind(folder, role)

			context.setAttribute(folder, "Role", "admin")
			expect(writes).toBe(0)

			context.setAttribute(folder, "Role", "guest")
			expect(writes).toBe(1)
			expect(role.Value).toBe("guest")

			disconnect()
		end)
	end)
end
