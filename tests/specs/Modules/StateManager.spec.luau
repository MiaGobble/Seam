return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Instance = context.Instance
	local Value = context.Seam.Value
	local Computed = context.Seam.Computed

	local StateManager = context.requirePath({ "Modules", "StateManager" })

	describe("StateManager", function()
		it("copies a state onto a Seam object through its setter when the source changes", function()
			local source = Value("Open")
			local target = context.Seam.Spring("Closed", 20, 1)
			local bucket = StateManager.AttachStateToObject(target, {
				Value = function()
					return source:Get()
				end,
				PropertyName = "Target",
				Source = source,
			})

			expect(target:Get()).toBe("Open")
			source:Set("Hidden")
			expect(target:Get()).toBe("Hidden")

			bucket:Destroy()
			source:Set("Ignored")
			expect(target:Get()).toBe("Hidden")

			source:Destroy()
			target:Destroy()
		end)

		it("updates an instance property from the heartbeat", function()
			local folder = Instance.new("Folder")
			local current = "Panel"
			local reads = 0
			local bucket = StateManager.AttachStateToObject(folder, {
				Value = function()
					reads += 1
					return current
				end,
				PropertyName = "Name",
			})

			expect(folder.Name).toBe("Panel")

			context.step(0)
			local readsAfterRepeat = reads
			expect(folder.Name).toBe("Panel")

			current = "Drawer"
			context.step(0)
			expect(folder.Name).toBe("Drawer")
			expect(reads > readsAfterRepeat).toBe(true)

			bucket:Destroy()
			current = "Ignored"
			context.step(0)
			expect(folder.Name).toBe("Drawer")

			context.task.wait()
			context.task.wait()
		end)

		it("replaces a previous binding of the same source, object, and property", function()
			local folder = Instance.new("Folder")
			local source = Value("Panel")
			local reads = 0
			local first = StateManager.AttachStateToObject(folder, {
				Value = function()
					reads += 1
					return source:Get()
				end,
				PropertyName = "Name",
				Source = source,
			})
			local readsAfterFirst = reads

			StateManager.AttachStateToObject(folder, {
				Value = function()
					reads += 1
					return source:Get()
				end,
				PropertyName = "Name",
				Source = source,
			})

			local readsAfterSecond = reads
			expect(readsAfterSecond > readsAfterFirst).toBe(true)

			source:Set("Drawer")
			expect(reads - readsAfterSecond).toBe(1)
			expect(folder.Name).toBe("Drawer")

			first:Destroy()
			source:Destroy()
		end)

		it("updates an instance bound to a Value as soon as it changes, without a heartbeat", function()
			local folder = Instance.new("Folder")
			local name = Value("Panel")
			name:Bind(folder, "Name")

			expect(folder.Name).toBe("Panel")
			name:Set("Drawer")
			expect(folder.Name).toBe("Drawer")

			name:Destroy()
			context.task.wait()
			context.task.wait()
		end)

		it("updates an instance bound to a Computed as soon as it changes, without a heartbeat", function()
			local folder = Instance.new("Folder")
			local source = Value("Panel")
			local label = Computed(function(use)
				return `{use(source)}Label`
			end)
			label:Bind(folder, "Name")

			expect(folder.Name).toBe("PanelLabel")
			source:Set("Drawer")
			expect(folder.Name).toBe("DrawerLabel")

			label:Destroy()
			source:Destroy()
			context.task.wait()
			context.task.wait()
		end)

		it("keeps a binding while the instance is unparented and drops it once destroyed", function()
			local parent = Instance.new("Folder")
			local folder = Instance.new("Folder")
			local name = Value("Panel")
			name:Bind(folder, "Name")

			folder.Parent = parent
			context.fireEvent(folder, "AncestryChanged")
			folder.Parent = nil
			context.fireEvent(folder, "AncestryChanged")
			context.task.wait()

			name:Set("Drawer")
			expect(folder.Name).toBe("Drawer")

			-- A binding that outlived the instance would throw here by writing to it.
			context.destroyInstance(folder)
			name:Set("Ignored")

			name:Destroy()
		end)

		it("warns and skips a value whose type does not match the property", function()
			local folder = Instance.new("Folder")
			folder.Name = "Folder"
			local bucket = StateManager.AttachStateToObject(folder, {
				Value = function()
					return 1
				end,
				PropertyName = "Name",
			})

			expect(folder.Name).toBe("Folder")
			expect(context.takeWarns()[1]).toContain("expected type")
			bucket:Destroy()
		end)

		it("rejects objects that cannot receive a state", function()
			expect(function()
				StateManager.AttachStateToObject({}, {
					Value = function()
						return 1
					end,
					PropertyName = "Value",
				})
			end).toThrow("Attempted to attach non-state")
		end)
	end)
end
