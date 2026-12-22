-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local Children = require(script.Parent.Children)
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)
local Descriptions = require(Modules.Descriptions)
local IsState = require(script.Parent.Parent.Utilities.IsState)
local Types = require(Modules.Types)

local function ApplyIndexBinding(indexBinding : any, object : Instance, property : any)
	if typeof(indexBinding) == "table" and typeof(indexBinding.Bind) == "function" then
		return indexBinding:Bind(object, property)
	end

	return indexBinding(object, property)
end

local function New(class : string | Instance, properties : {[any] : any})
	local Object : any

	if typeof(class) == "Instance" then
		Object = class
	elseif typeof(class) == "string" then
		Object = Instance.new(class)
	else
		error(`Invalid class type! Expected string or instance, got {typeof(class)}: {CreateDeepTraceback()}`)
	end

	for index, property in properties do
		if Descriptions.IsPropertyKey(index) then
			-- A seam index is something like Attribute, Children, or Lifetime
			ApplyIndexBinding(index, Object, property)
		elseif typeof(index) == "table" or typeof(index) == "function" then
			error(`Object hydration received invalid index type! Expected Seam object or string, got {typeof(index)} ({Object:GetFullName()}); {CreateDeepTraceback()}`)
		elseif typeof(index) == "number" then -- Allows for implicit
			Children(Object, property)
		elseif typeof(property) == "table" or typeof(property) == "function" then
			if IsState(property) then
				-- A seam object is something like Computed, Value, or Spring
				property:Bind(Object, index)
			else
				error(`Invalid property type! Expected Seam object or string, got {typeof(property)}: {CreateDeepTraceback()}`)
			end
		else
			Object[index] = property
		end
	end

	return Object
end

Descriptions.Describe(New, {Scoping = "Allowed"})

return New :: Types.NewConstructor
