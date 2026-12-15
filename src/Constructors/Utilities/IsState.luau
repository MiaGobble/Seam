return function(checkedValue : any?) : boolean
	return typeof(checkedValue) == "table" and checkedValue.__SEAM_STATE == true
end
