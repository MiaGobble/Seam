-- Imports
local Modules = script.Parent.Parent.Parent.Modules
local ConstructorMetadata = require(Modules.ConstructorMetadata)
local CreateDeepTraceback = require(Modules.CreateDeepTraceback)
local Children = require(script.Parent.Children)

local function ApplyIndexBinding(indexBinding : any, object : Instance, property : any)
	if typeof(indexBinding) == "table" and typeof(indexBinding.Bind) == "function" then
		return indexBinding:Bind(object, property)
	end

	return indexBinding(object, property)
end

return function(class : string | Instance | (any?, {[any] : any}) -> any, properties : {[any] : any}, thisScope : any?)
	local Object : any = nil
	local ComponentConstructor : ((any?, {[any] : any}) -> any)? = nil

	if typeof(class) == "Instance" then
		-- Hydration
		Object = class
	elseif typeof(class) == "string" then
		-- Construction
		Object = Instance.new(class)
	elseif typeof(class) == "table" and class.__SEAM_COMPONENT then
		-- Custom component
		ComponentConstructor = class :: any
	else
		-- Invalid class
		error(`Invalid class type! Expected string or instance, got {typeof(class)}: {CreateDeepTraceback()}`)
	end

	if Object then
		-- Normal construction or hydration
		for index, property in properties do
			local IndexType = ConstructorMetadata.GetType(index)

			if IndexType == "index" then
				-- A seam index is something like Attribute, Children, or Lifetime
				ApplyIndexBinding(index, Object, property)
			elseif typeof(index) == "table" then
				local LegacyIndexType = ConstructorMetadata.GetType(index)

				if LegacyIndexType == "index" then
					ApplyIndexBinding(index, Object, property)
				else
					error(`Object hydration recieved invalid index type! Expected Seam object or string, got table ({Object:GetFullName()}); {CreateDeepTraceback()}`)
				end
			elseif typeof(index) == "number" then -- Allows for implicit
				Children(Object, property)
			elseif typeof(property) == "table" or typeof(property) == "function" then
				if ConstructorMetadata.GetType(property) == "object" then
					-- A seam object is something like Computed, Value, or Spring
					property(Object, index)
				else
					error(`Invalid property type! Expected Seam object or string, got table: {CreateDeepTraceback()}`)
				end
			else
				Object[index] = property
			end
		end
	else
		-- Custom component
		if ComponentConstructor == nil then
			error(`Invalid component constructor type! Expected callable component, got {typeof(class)}: {CreateDeepTraceback()}`)
		end

		Object = ComponentConstructor(thisScope, properties)
	end

	return Object
end
