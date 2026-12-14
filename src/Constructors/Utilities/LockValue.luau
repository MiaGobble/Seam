return function(lockedValue : any) : nil
	if typeof(lockedValue) ~= "table" or lockedValue.__SEAM_OBJECT ~= "Value" then
		error("You can only lock a value state")
	end

	lockedValue.__SEAM_LOCKED = true
	lockedValue:Destroy()
	return nil
end
