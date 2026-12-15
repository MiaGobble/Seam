return function(object : Instance, callback : () -> nil)
	object.Destroying:Once(callback)
end
