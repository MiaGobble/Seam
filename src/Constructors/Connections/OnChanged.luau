return function(object : any, callback : (propertyChanged : string, newValue : any) -> nil) : RBXScriptConnection
	-- Fortunately, states also have a Changed signal, so this works out perfectly
	-- for states as well!

	return (object.Changed :: RBXScriptSignal):Connect(function(propertyName : string)
		callback(propertyName, object[propertyName])
	end)
end
