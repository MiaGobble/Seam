return function(state : any?, newValue : any?) : any?
	if state == nil then
		return newValue
	end

	if typeof(state) == "table" and state.Value ~= nil then
		state.Value = newValue
	end

	return newValue
end
