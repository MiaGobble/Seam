return function(object : any, callback : (attachedInstance : Instance) -> nil)
	return (object.AttachedToInstance :: RBXScriptSignal):Connect(callback)
end
