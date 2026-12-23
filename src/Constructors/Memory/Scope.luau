-- Constants
-- A user's own New or ForPairs takes the scope last, at this argument or later. Any other function takes it first.
const REPLACED_SCOPE_POSITIONS : {[string] : number} = {
	New = 3,
	ForPairs = 4,
}

-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Descriptions = require(Modules.Descriptions)
local Bucket = require(Modules.Bucket)
local Configuration = require(Modules.Configuration)
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)

-- A scope is destroyed while it has no bucket. Read it raw, because indexing a missing key runs the scope's __index.
local function IsScopeDestroyed(scope : any) : boolean
	return rawget(scope, "Bucket") == nil
end

-- Gives a destroyed scope a fresh bucket, and puts it back in its old parent if that parent is still open
local function ReopenScope(scope : any)
	rawset(scope, "Bucket", Bucket.new())

	local FormerParentScope = rawget(scope, "FormerParentScope")
	rawset(scope, "FormerParentScope", nil)

	if FormerParentScope ~= nil and not IsScopeDestroyed(FormerParentScope) then
		rawset(scope, "ParentScope", FormerParentScope)
		rawget(FormerParentScope, "Bucket"):Add(scope)
	end
end

-- True when the scope can be used. With AllowScopeReuse on, a destroyed scope is reopened instead of refusing.
local function CanUseScope(scope : any, action : string) : boolean
	if not IsScopeDestroyed(scope) then
		return true
	end

	if Configuration.Get("AllowScopeReuse") then
		ReopenScope(scope)
		return true
	end

	warn(`Attempted to {action} but scope is already destroyed: {CreateDeepTraceback()}`)
	return false
end

-- How a scope calls an object: call(scope, ...)
local function GetScopedCall(key : string, object : any) : (scope : any, ...any) -> ...any
	local ObjectDescription = Descriptions.Get(object)

	if ObjectDescription ~= nil then
		if ObjectDescription.Scoping == "Forbidden" then
			error(`{key} is not a valid scopable Seam object`)
		end

		return ObjectDescription.CallInScope or function(_, ... : any)
			return object(...)
		end
	end

	if typeof(object) ~= "function" then
		error(`{key} is not a valid scopable Seam object`)
	end

	local ScopePosition = REPLACED_SCOPE_POSITIONS[key]

	if ScopePosition == nil then
		return object
	end

	return function(scope : any, ... : any)
		local Arguments = table.pack(...)
		local Position = math.max(Arguments.n + 1, ScopePosition)

		Arguments[Position] = scope

		return object(table.unpack(Arguments, 1, Position))
	end
end

-- Takes ownership of scopedObjects, so callers pass a table nobody else holds
local function CreateScope(scopedObjects : {[string] : any})
	local Wrappers : {[string] : (...any) -> ...any} = {}
	local InheritMetatable = nil -- Shared by every inner scope, created on the first InnerScope call

	local ScopeInstance = {}

	ScopeInstance.__SEAM_OBJECT = "Scope"

	function ScopeInstance.InnerScope(self : any, newScopedObjects : {[string] : any}?)
		if not CanUseScope(self, "create inner scope") then
			return
		end

		if InheritMetatable == nil then
			InheritMetatable = {__index = scopedObjects}
		end

		-- The inner scope keeps only its own overrides. Anything else is looked up in this scope's objects.
		local InnerScopedObjects = if newScopedObjects ~= nil then table.clone(newScopedObjects) else {}
		local NewScope = CreateScope(setmetatable(InnerScopedObjects, InheritMetatable))

		NewScope.ParentScope = self
		rawget(self, "Bucket"):Add(NewScope) -- Add the new sub-scope to the parent bucket

		return NewScope
	end

	function ScopeInstance.AddObject<T>(self : any, object : T)
		if not CanUseScope(self, "add object to scope") then
			return
		end

		return rawget(self, "Bucket"):Add(object)
	end

	function ScopeInstance.RemoveObject(self : any, object : any)
		if not CanUseScope(self, "remove object from scope") then
			return
		end

		rawget(self, "Bucket"):Remove(object)
	end

	function ScopeInstance.CleanInnerScopes(self : any)
		if not CanUseScope(self, "clean inner scopes") then
			return
		end

		local ScopeBucket = rawget(self, "Bucket")
		local Queue = ScopeBucket.CleanupQueue

		-- Backwards, because Remove swaps the last pair into the removed slot.
		for index = #Queue - 1, 1, -2 do
			local Object = Queue[index]

			if typeof(Object) == "table" and Object.__SEAM_OBJECT == "Scope" then
				Object:Destroy()
				ScopeBucket:Remove(Object)
			end
		end
	end

	function ScopeInstance.Destroy(self : any)
		if IsScopeDestroyed(self) then
			-- A reusable scope can be destroyed any number of times
			if not Configuration.Get("AllowScopeReuse") then
				warn(`Attempted to destroy scope but scope is already destroyed: {CreateDeepTraceback()}`)
			end

			return
		end

		-- Cleared first, so the objects being cleaned up see this scope as destroyed
		local ScopeBucket = rawget(self, "Bucket")
		rawset(self, "Bucket", nil)
		ScopeBucket:Destroy()

		local ParentScope = rawget(self, "ParentScope")

		if ParentScope then
			-- When an inner scope is destroyed, remove it from the parent scope
			local ParentBucket = rawget(ParentScope, "Bucket")

			if ParentBucket and not ParentBucket.IsCleaning then
				ParentBucket:Remove(self)
			end

			rawset(self, "ParentScope", nil)
			rawset(self, "FormerParentScope", ParentScope) -- Remembered in case the scope is reused
		end
	end

	local function IndexScope(self : any, key : string)
		if not CanUseScope(self, `index a scope with {key}`) then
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

		local Call = GetScopedCall(key, Object)
		local ObjectDescription = Descriptions.Get(Object)
		local IsSelfTracked = ObjectDescription ~= nil and ObjectDescription.IsSelfTracked == true

		-- Calls the object and adds whatever it returns to the scope's bucket, unless it does that itself
		local function Wrapper(_, ... : any)
			if not CanUseScope(self, `use something in scope ({key})`) then
				return
			end

			if IsSelfTracked then
				return Call(self, ...)
			end

			local Tuple = {Call(self, ...)}

			if #Tuple == 0 then
				return
			end

			local ScopeBucket = rawget(self, "Bucket")

			for _, thisValue in Tuple do
				ScopeBucket:Add(thisValue)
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

return Descriptions.Describe(function(scopedObjects : {[string] : any}?)
	-- Cloned so later changes to the caller's table do not reach the scope
	return CreateScope(if scopedObjects ~= nil then table.clone(scopedObjects) else {})
end, {Scoping = "Allowed"})
