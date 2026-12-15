-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Bucket = require(Modules.Bucket)
local ConstructorMetadata = require(Modules.ConstructorMetadata)
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)

-- Takes ownership of scopedObjects, so callers pass a table nobody else holds
local function CreateScope(scopedObjects : {[string] : any})
	local IsDestroyed = false
	local Wrappers : {[string] : (...any) -> ...any} = {}
	local InheritMetatable = nil -- Shared by every inner scope, created on the first InnerScope call

	local ScopeInstance = {}

	ScopeInstance.__SEAM_OBJECT = "Scope"

	function ScopeInstance.InnerScope(self : any, newScopedObjects : {[string] : any}?)
		if IsDestroyed then
			warn(`Attempted to create inner scope but scope is already destroyed: {CreateDeepTraceback()}`)
			return
		end

		if InheritMetatable == nil then
			InheritMetatable = {__index = scopedObjects}
		end

		-- The inner scope keeps only its own overrides. Anything else is looked up in this scope's objects.
		local InnerScopedObjects = if newScopedObjects ~= nil then table.clone(newScopedObjects) else {}
		local NewScope = CreateScope(setmetatable(InnerScopedObjects, InheritMetatable))

		NewScope.ParentScope = self
		self.Bucket:Add(NewScope) -- Add the new sub-scope to the parent bucket

		return NewScope
	end

	function ScopeInstance.AddObject<T>(self : any, object : T)
		if IsDestroyed then
			warn(`Attempted to add object to scope but scope is already destroyed: {CreateDeepTraceback()}`)
			return
		end

		return self.Bucket:Add(object)
	end

	function ScopeInstance.RemoveObject(self : any, object : any)
		if IsDestroyed then
			warn(`Attempted to remove object from scope but scope is already destroyed: {CreateDeepTraceback()}`)
			return
		end

		self.Bucket:Remove(object)
	end

	function ScopeInstance.CleanInnerScopes(self : any)
		if IsDestroyed then
			warn(`Attempted to clean inner scopes but scope is already destroyed: {CreateDeepTraceback()}`)
			return
		end

		local Queue = self.Bucket.CleanupQueue

		-- Backwards, because Remove swaps the last pair into the removed slot.
		for index = #Queue - 1, 1, -2 do
			local Object = Queue[index]

			if typeof(Object) == "table" and Object.__SEAM_OBJECT == "Scope" then
				Object:Destroy()
				self.Bucket:Remove(Object)
			end
		end
	end

	function ScopeInstance.Destroy(self : any)
		if IsDestroyed then
			warn(`Attempted to destroy scope but scope is already destroyed: {CreateDeepTraceback()}`)
			return
		end

		IsDestroyed = true
		self.Bucket:Destroy()
		self.Bucket = nil

		local ParentScope = rawget(self, "ParentScope")

		if ParentScope then
			-- When an inner scope is destroyed, remove it from the parent scope
			local ParentBucket = rawget(ParentScope, "Bucket")

			if ParentBucket and not ParentBucket.IsCleaning then
				ParentBucket:Remove(self)
			end

			rawset(self, "ParentScope", nil)
		end
	end

	local function IndexScope(self : any, key : string)
		if IsDestroyed then
			warn(`Attempted to index a scope with {key} but scope is already destroyed: {CreateDeepTraceback()}`)
			return
		end

		if not key then
			warn(`Attempt to index a scope with nil{"\n"}{CreateDeepTraceback()}`)
			return
		end

		-- Every scope:Value(...) call indexes the scope, so each wrapper is built once and reused
		local CachedWrapper = Wrappers[key]

		if CachedWrapper ~= nil then
			return CachedWrapper
		end

		local Object = scopedObjects[key]

		if Object == nil then
			warn(`Attempt to index a scope with {key} when it does not exist in scope{"\n"}{CreateDeepTraceback()}`)
			return nil
		end

		local CanBeScoped = ConstructorMetadata.GetCanBeScoped(Object)

		if typeof(Object) == "function" then
			if CanBeScoped ~= nil and CanBeScoped ~= true then
				error("Object is not a valid scopable Seam object")
			end
		elseif typeof(Object) ~= "table" or CanBeScoped ~= true then
			error("Object is not a valid scopable Seam object")
		end

		-- Calls the object and adds whatever it returns to the scope's bucket
		local function Wrapper(_, ...)
			if not self.Bucket then -- If the bucket instance doesn't exist, the scope is likely destroyed
				warn(`Attempted to use something in scope ({key}) but scope is already destroyed: {CreateDeepTraceback()}`)
				return
			end

			local Tuple

			if key == "New" then
				-- New takes the scope as its last argument
				local Arguments = {...}

				table.insert(Arguments, self)
				Tuple = {Object(table.unpack(Arguments))}
			elseif key == "ForPairs" then
				-- ForPairs takes the scope after its optional comparator, so each entry gets an inner scope
				local TrackedValue, Callback, IsEqual = ...

				Tuple = {Object(TrackedValue, Callback, IsEqual, self)}
			elseif typeof(Object) == "function" and CanBeScoped == nil then
				-- A non-Seam function takes the scope as its first argument
				Tuple = {Object(self, ...)}
			else
				Tuple = {Object(...)}
			end

			if #Tuple == 0 then
				return
			end

			for _, thisValue in Tuple do
				self.Bucket:Add(thisValue)
			end

			return table.unpack(Tuple)
		end

		Wrappers[key] = Wrapper

		return Wrapper
	end

	setmetatable(ScopeInstance, {__index = IndexScope})

	ScopeInstance.ScopedObjects = scopedObjects
	ScopeInstance.Bucket = Bucket.new()
	ScopeInstance.ParentScope = nil

	return ScopeInstance
end

return function(scopedObjects : {[string] : any}?)
	-- Cloned so later changes to the caller's table do not reach the scope
	return CreateScope(if scopedObjects ~= nil then table.clone(scopedObjects) else {})
end
