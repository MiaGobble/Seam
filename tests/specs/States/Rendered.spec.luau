return function(context)
	local describe = context.describe
	local it = context.it
	local expect = context.expect
	local Seam = context.Seam

	local Rendered = Seam.Rendered
	local OnChanged = Seam.OnChanged

	describe("Rendered", function()
		it("runs once on read and again on each frame with the elapsed time", function()
			local samples = {}
			local rendered = Rendered(function(deltaTime)
				table.insert(samples, deltaTime)
				return #samples
			end)

			expect(rendered.Value).toBe(1)
			expect(samples[1]).toBe(0)

			context.advance(0.25)
			context.step(0.25)
			expect(samples[2]).toBeCloseTo(0.25)
			expect(rendered.Value).toBe(2)

			rendered:Destroy()
			context.advance(0.25)
			context.step(0.25)
			expect(#samples).toBe(2)
		end)

		it("does not notify listeners when the frame value stays the same", function()
			local rendered = Rendered(function()
				return 1
			end)

			expect(rendered.Value).toBe(1)

			local fires = 0
			OnChanged(rendered, function()
				fires += 1
			end)

			context.advance(0.25)
			context.step(0.25)
			expect(rendered.Value).toBe(1)
			expect(fires).toBe(0)

			rendered:Destroy()
		end)
	end)
end
