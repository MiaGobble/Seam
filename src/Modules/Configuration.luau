local Configuration = {}

-- Constants
const DEFAULTS = {
	MaxAnimationFPS = math.huge, -- How many times a second springs and tweens update
	MaxRenderedFPS = math.huge, -- How many times a second Rendered callbacks run
}

const POSITIVE_SETTINGS = {"MaxAnimationFPS", "MaxRenderedFPS"}

-- Variables
local Settings : {[string] : any} = table.clone(DEFAULTS)

-- Internal modules read settings through here
function Configuration.Get(key : string) : any
	return Settings[key]
end

local function AssertValidSetting(key : string, value : any)
	local Default = DEFAULTS[key]

	if Default ~= nil and typeof(value) ~= typeof(Default) then
		error(`Seam setting {key} must be a {typeof(Default)}, got {typeof(value)}`)
	end

	if table.find(POSITIVE_SETTINGS, key) and value <= 0 then
		error(`Seam setting {key} must be above 0, got {value}`)
	end
end

function Configuration.Set(configuration : {[string] : any})
	for key, value in configuration do
		AssertValidSetting(key, value)
	end

	-- Checked first, so a bad setting leaves every setting unchanged
	for key, value in configuration do
		Settings[key] = value
	end
end

return Configuration
