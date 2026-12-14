return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam

	local Resource = Seam.Resource
	local OnChanged = Seam.OnChanged

	describe("Resource", function()
		it("resolves a synchronous loader as Ready", function()
			local loads = 0
			local resource = Resource(function()
				loads += 1
				return "map"
			end)

			expect(resource:GetStatus()).toBe("Ready")
			expect(resource:Get()).toBe("map")
			expect(resource:GetError()).toBeNil()
			expect(loads).toBe(1)

			local fires = 0
			OnChanged(resource, function()
				fires += 1
			end)
			resource:Refresh()
			expect(loads).toBe(2)
			expect(resource:Get()).toBe("map")
			expect(fires).toBe(2)
			resource:Destroy()
		end)

		it("records loader errors", function()
			local resource = Resource(function()
				error("missing file")
			end)

			expect(resource:GetStatus()).toBe("Error")
			expect(tostring(resource:GetError())).toContain("missing file")
			expect(resource:Get()).toBeNil()
			resource:Destroy()
		end)

		it("ignores a loader that finishes after a newer refresh", function()
			local release = false
			local calls = 0
			local resource = Resource(function()
				calls += 1
				local id = calls
				while not release do
					context.task.wait()
				end

				return id
			end)

			expect(resource:GetStatus()).toBe("Loading")
			resource:Refresh()
			expect(calls).toBe(2)

			release = true
			for _ = 1, 10 do
				if resource:GetStatus() == "Ready" then
					break
				end

				context.task.wait()
			end

			expect(resource:GetStatus()).toBe("Ready")
			expect(resource:Get()).toBe(2)
			resource:Destroy()
		end)

		it("accepts direct Value, Status, and Error writes", function()
			local resource = Resource(function()
				return 1
			end)

			resource:SetStatus("Idle")
			resource:SetError("held")
			expect(resource:GetStatus()).toBe("Idle")
			expect(resource:GetError()).toBe("held")

			resource:Set(5)
			expect(resource:Get()).toBe(5)
			expect(resource:GetStatus()).toBe("Ready")
			expect(resource:GetError()).toBeNil()
			resource:Destroy()
		end)
	end)
end
