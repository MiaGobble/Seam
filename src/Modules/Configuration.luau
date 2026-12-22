local Configuration = {}

-- Constants
const DEFAULTS = {
	MaxAnimationFPS = math.huge, -- How many times a second springs and tweens update
	MaxRenderedFPS = math.huge, -- How many times a second Rendered callbacks run
	IgnoreValueType = false, -- Lets a Value change type after its first non-nil value
	CloneTableValues = true, -- Values copy tables they are given, and copy along the path when edited
	AllowBatching = true, -- Batches hold updates back until the outermost one ends
	DeferUpdates = false, -- Holds every update back until the current code finishes, then runs them together
	AllowScopeReuse = false, -- Lets a destroyed scope be used again instead of warning
	-- AnimationSignal starts unset, which means PreRender on the client and Heartbeat on the server
}

const POSITIVE_SETTINGS = {"MaxAnimationFPS", "MaxRenderedFPS"}
const SIGNAL_SETTINGS = {"AnimationSignal"}

-- Variables
local Settings : {[string] : any} = table.clone(DEFAULTS)

-- An RBXScriptSignal, or a custom signal with a Connect method
local function IsSignal(value : any) : boolean
	if typeof(value) == "RBXScriptSignal" then
		return true
	end

	return typeof(value) == "table" and typeof(value.Connect) == "function"
end

local function AssertValidSetting(key : string, value : any)
	local Default = DEFAULTS[key]

	if Default ~= nil and typeof(value) ~= typeof(Default) then
		error(`Seam setting {key} must be a {typeof(Default)}, got {typeof(value)}`)
	end

	if table.find(POSITIVE_SETTINGS, key) and value <= 0 then
		error(`Seam setting {key} must be above 0, got {value}`)
	end

	if table.find(SIGNAL_SETTINGS, key) and not IsSignal(value) then
		error(`Seam setting {key} must be a signal with a Connect method, got {typeof(value)}`)
	end
end

-- Internal modules read settings through here
function Configuration.Get(key : string) : any
	return Settings[key]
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
