local Bucket = requirePath("Modules", "Bucket")

-- A promise stub that keeps its finally callback and records whether it was cancelled
local function fakePromise(status)
	local promise = { isCancelled = false }

	function promise.getStatus()
		return status
	end

	function promise.finally(_self, callback)
		promise.onFinally = callback
	end

	function promise.cancel()
		promise.isCancelled = true
	end

	return promise
end

it("cleans functions, instances, threads, and named methods", function()
	local bucket = Bucket.new()
	local hits = 0
	local root = Instance.new("Folder")
	local child = Instance.new("Part")
	child.Parent = root

	bucket:Add(function()
		hits += 1
	end)
	bucket:Add({
		wipe = function()
			hits += 1
		end,
	}, "wipe")
	bucket:Add(child)

	local thread = task.spawn(function()
		task.wait(30)
	end)
	bucket:Add(thread)
	bucket:Destroy()

	expect(hits).toBe(2)
	expect(child.Parent).toBeNil()
	expect(coroutine.status(thread)).toBe("dead")
	bucket:Destroy()
end)

it("removes objects, extends into a child bucket, and wraps destroy", function()
	local bucket = Bucket.new()
	local hits = 0
	local removed = function()
		hits += 1
	end

	bucket:Add(removed)
	bucket:Remove(removed)

	local child = bucket:Extend()
	child:Add(function()
		hits += 1
	end)

	bucket:GetWrappedDestroy()()
	expect(hits).toBe(1)
	removed()
	expect(hits).toBe(2)
end)

it("rejects new work while cleaning and validates promises", function()
	local bucket = Bucket.new()
	local message = nil
	bucket:Add(function()
		local ok, err = pcall(function()
			bucket:Add(function() end)
		end)
		if not ok then
			message = tostring(err)
		end
	end)
	bucket:Destroy()
	expect(message).toContain("during cleanup")

	local fresh = Bucket.new()
	expect(function()
		fresh:Add({})
	end).toThrow("No cleanup function")
	expect(function()
		fresh:AddPromise({})
	end).toThrow("promise")

	local settled = fakePromise("Resolved")
	local finished = fakePromise("Started")
	fresh:AddPromise(settled)
	fresh:AddPromise(finished)
	finished.onFinally()
	fresh:Destroy()
	expect(settled.isCancelled).toBe(false)
	expect(finished.isCancelled).toBe(false)

	local live = Bucket.new()
	local running = fakePromise("Started")
	live:AddPromise(running)
	live:Destroy()
	expect(running.isCancelled).toBe(true)
end)

it("cleans the newest object first after a reverse", function()
	local bucket = Bucket.new()
	local cleaned = {}

	for index = 1, 3 do
		bucket:Add({
			Destroy = function()
				table.insert(cleaned, index)
			end,
		})
	end

	bucket:Reverse()
	bucket:Destroy()
	expect(cleaned).toEqual({ 3, 2, 1 })
end)
