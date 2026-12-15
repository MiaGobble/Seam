return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam
	local Instance = context.Instance

	local Scope = Seam.Scope
	local Value = Seam.Value
	local Computed = Seam.Computed
	local New = Seam.New

	describe("Scope", function()
		it("cleans every inner scope and keeps its other objects", function()
			local scope = Scope({})
			local innerCleanups = 0
			local ownCleanups = 0

			scope:AddObject(function()
				ownCleanups += 1
			end)

			for _ = 1, 4 do
				local inner = scope:InnerScope()

				inner:AddObject(function()
					innerCleanups += 1
				end)
			end

			scope:AddObject(function()
				ownCleanups += 1
			end)

			scope:CleanInnerScopes()
			context.task.wait()
			expect(innerCleanups).toBe(4)
			expect(ownCleanups).toBe(0)

			scope:Destroy()
			context.task.wait()
			expect(ownCleanups).toBe(2)
		end)

		it("constructs scoped values and destroys them with the scope", function()
			local destroyed = 0
			local scope = Scope({
				Value = Value,
				Computed = Computed,
				Track = function()
					return {
						Destroy = function()
							destroyed += 1
						end,
					}
				end,
			})

			local amount = scope:Value(2)
			local doubled = scope:Computed(function(use)
				return use(amount) + 1
			end)
			scope:Track()

			expect(doubled:Get()).toBe(3)
			amount:Set(5)
			expect(doubled:Get()).toBe(6)

			scope:Destroy()
			expect(destroyed).toBe(1)

			local warns = context.takeWarns()
			expect(#warns > 0).toBe(false)
			scope:Destroy()
			expect(context.takeWarns()[#context.takeWarns()]).toContain("already destroyed")
		end)

		it("passes the scope to plain functions and to New", function()
			local seen = nil
			local function Widget(innerScope, properties)
				return innerScope:New("Folder", {
					Name = properties.Text,
				})
			end

			local scope = Scope({
				New = New,
				Mark = function(innerScope)
					seen = innerScope
				end,
			})

			scope:Mark()
			expect(seen).toBe(scope)

			local folder = Widget(scope, { Text = "Panel" })
			expect(folder.Name).toBe("Panel")

			local root = Instance.new("Folder")
			folder.Parent = root
			scope:Destroy()
			expect(folder.Parent).toBeNil()
		end)

		it("nests inner scopes and can forget an object before cleanup", function()
			local hits = 0
			local function marker()
				return function()
					hits += 1
				end
			end

			local scope = Scope({
				Marker = marker,
			})
			local inner = scope:InnerScope()
			local kept = marker()
			local removed = marker()

			inner:Marker()
			scope:AddObject(kept)
			scope:AddObject(removed)
			scope:RemoveObject(removed)
			inner:Destroy()
			expect(hits).toBe(1)

			scope:Destroy()
			expect(hits).toBe(2)
			removed()
			expect(hits).toBe(3)
		end)

		it("looks up parent objects from an inner scope without copying them", function()
			local calls = {}
			local function parentMarker()
				table.insert(calls, "parent")
			end
			local function innerMarker()
				table.insert(calls, "inner")
			end
			local function shared()
				table.insert(calls, "shared")
			end

			local scope = Scope({
				Marker = parentMarker,
				Shared = shared,
			})
			local overrides = { Marker = innerMarker }
			local inner = scope:InnerScope(overrides)
			local deeper = inner:InnerScope()

			inner:Marker()
			inner:Shared()
			deeper:Marker()
			deeper:Shared()
			expect(table.concat(calls, ",")).toBe("inner,shared,inner,shared")

			expect(rawget(inner.ScopedObjects, "Shared")).toBeNil()
			expect(overrides.Shared).toBeNil()

			scope.ScopedObjects.Added = shared
			deeper:Added()
			expect(calls[#calls]).toBe("shared")
			expect(#calls).toBe(5)

			scope:Destroy()
		end)

		it("rejects objects that cannot be scoped", function()
			local scope = Scope({
				Children = Seam.Children,
				Batch = Seam.Batch,
			})

			expect(function()
				return scope.Children
			end).toThrow("not a valid scopable Seam object")

			expect(function()
				return scope.Batch
			end).toThrow("not a valid scopable Seam object")

			scope:Destroy()
			expect(scope.Value).toBeNil()
			expect(context.takeWarns()[1]).toContain("already destroyed")
		end)
	end)
end
