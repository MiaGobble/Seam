return function(checkedValue : any?) : boolean
	if typeof(checkedValue) ~= "table" then
		return false -- Not a component since it's not a table
	end

	if checkedValue.__SEAM_COMPONENT then
		return true -- Is a state since the value has a component symbol
	end

	return false -- Default to false
end
