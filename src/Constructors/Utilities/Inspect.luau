return function(object : any, debugName : string)
	if not debugName then
		error("Expected DebugName, got nil")
	end

	return (object.Changed :: RBXScriptSignal):Connect(function(propertyName : string)
		if not propertyName then
			print(`SEAM_{debugName}.Value changed, unknown property that changed`)
			return
		end

		print(`SEAM_{debugName}.Value = {object[propertyName]}`)
	end)
end
