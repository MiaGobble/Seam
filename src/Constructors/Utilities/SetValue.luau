return function(state : any?, newValue : any?) : any?
	if typeof(state) == "table" and typeof(state.Set) == "function" then
		state:Set(newValue)
	end

	return newValue
end
