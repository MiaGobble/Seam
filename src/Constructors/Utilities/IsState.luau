local RECOGNIZED_STATE_SYMBOLS = {
	"Spring",
	"Tween",
	"Bezier",
	"Resource",
	"ComputedInstance",
	"RenderedInstance",
	"Value",
}

return function(checkedValue : any?) : boolean
	if typeof(checkedValue) ~= "table" then
		return false -- Not a state since it's not a table
	end

	if not checkedValue.__SEAM_OBJECT then
		return false -- Not a state since it's not from Seam or not a Seam object
	end

	if table.find(RECOGNIZED_STATE_SYMBOLS, tostring(checkedValue.__SEAM_OBJECT)) then
		return true -- Is a state since the symbol can be coerced into a string from the recognized state symbols table
	end

	return false -- Default to false
end
