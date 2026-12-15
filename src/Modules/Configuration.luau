local Configuration = {}

-- Variables
local Settings : {[string] : any} = {}

-- Internal modules read settings through here. Nothing reads any yet.
function Configuration.Get(key : string) : any
	return Settings[key]
end

function Configuration.Set(configuration : {[string] : any})
	for key, value in configuration do
		Settings[key] = value
	end
end

return Configuration
