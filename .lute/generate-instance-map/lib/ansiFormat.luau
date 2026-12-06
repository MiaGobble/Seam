--[[
	ANSI escape sequences for terminal colors, text styles (SGR) and cursor control (CSI).

	Example:
	```luau
	print(AnsiFormat.ColorForeground("done", "Green"))
	print(AnsiFormat.Bold("important"))
	```
]]

const AnsiFormat = {}

-- Constants
const FOREGROUND_COLORS = {
	Black = "30m",
	Red = "31m",
	Green = "32m",
	Yellow = "33m",
	Blue = "34m",
	Magenta = "35m",
	Cyan = "36m",
	White = "37m",
	Default = "39m",
	["Bright Black"] = "90m",
	["Bright Red"] = "91m",
	["Bright Green"] = "92m",
	["Bright Yellow"] = "93m",
	["Bright Blue"] = "94m",
	["Bright Magenta"] = "95m",
	["Bright Cyan"] = "96m",
	["Bright White"] = "97m",
}

const BACKGROUND_COLORS = {
	Black = "40m",
	Red = "41m",
	Green = "42m",
	Yellow = "43m",
	Blue = "44m",
	Magenta = "45m",
	Cyan = "46m",
	White = "47m",
	Default = "49m",
	["Bright Black"] = "100m",
	["Bright Red"] = "101m",
	["Bright Green"] = "102m",
	["Bright Yellow"] = "103m",
	["Bright Blue"] = "104m",
	["Bright Magenta"] = "105m",
	["Bright Cyan"] = "106m",
	["Bright White"] = "107m",
}

const ERASE_MODES = {
	FromCursor = 0,
	ToCursor = 1,
	All = 2,
}

const function Escape(text : string) : string
	return "\x1b[" .. text
end

--[=[
	Wraps `text`, which starts with its SGR parameters, in an escape and resets with `terminator`.

	@param text string -- The SGR parameters followed by the text to style
	@param terminator string? -- The SGR parameters that undo the style (default `0m`)
	@return string -- The escaped text
]=]
const function EscapeClosed(text : string, terminator : string?) : string
	return `\x1b[{text}\x1b[{terminator or "0m"}`
end

const function FormatRgb(text : string, red : number, green : number, blue : number) : string
	return `{red // 1};{green // 1};{blue // 1}m{text}`
end

const function IsIntegerInRange(value : number, minimum : number, maximum : number) : boolean
	return value >= minimum and value <= maximum and value // 1 == value
end

--[=[
	Resolves the SGR parameter for a color name or code, falling back to the default color.

	@param color string | number -- A color name from `colors`, or a code from `minimum` to `maximum`
	@param colors {[string] : string} -- The color names and their parameters
	@param minimum number -- The lowest valid code
	@param maximum number -- The highest valid code
	@return string -- The SGR parameter
]=]
const function ResolveColor(color : string | number, colors : typeof(FOREGROUND_COLORS) | typeof(BACKGROUND_COLORS), minimum : number, maximum : number) : string
	if type(color) == "string" then
		return colors[color] or colors.Default
	elseif type(color) == "number" and IsIntegerInRange(color, minimum, maximum) then
		return `{color}m`
	end

	return colors.Default
end

const function ResolveColor256(color : number) : string
	return if IsIntegerInRange(color, 0, 255) then color .. "m" else "7m"
end

--[=[
	Resolves the erase mode for a name or a code up to `maximum`, falling back to 0 (from the cursor).

	@param mode (number | string)? -- A name from `ERASE_MODES`, or a code
	@param maximum number -- The highest valid code
	@return string -- The erase mode parameter
]=]
const function ResolveEraseMode(mode : (number | string)?, maximum : number) : string
	if type(mode) == "string" then
		return tostring(ERASE_MODES[mode] or 0)
	elseif type(mode) == "number" and IsIntegerInRange(mode, 0, maximum) then
		return tostring(mode)
	end

	return "0"
end

function AnsiFormat.ColorForeground(text : string, color : keyof<typeof(FOREGROUND_COLORS)> | string | number) : string
	return EscapeClosed(ResolveColor(color, FOREGROUND_COLORS, 30, 37) .. text, "39m")
end

function AnsiFormat.ColorBackground(text : string, color : keyof<typeof(BACKGROUND_COLORS)> | string | number) : string
	return EscapeClosed(ResolveColor(color, BACKGROUND_COLORS, 40, 47) .. text, "49m")
end

function AnsiFormat.ColorForeground256(text : string, color : number) : string
	return EscapeClosed("38;5;" .. ResolveColor256(color) .. text, "39m")
end

function AnsiFormat.ColorBackground256(text : string, color : number) : string
	return EscapeClosed("48;5;" .. ResolveColor256(color) .. text, "49m")
end

function AnsiFormat.ColorForegroundRgb(text : string, red : number, green : number, blue : number) : string
	return EscapeClosed("38;2;" .. FormatRgb(text, red, green, blue), "39m")
end

function AnsiFormat.ColorBackgroundRgb(text : string, red : number, green : number, blue : number) : string
	return EscapeClosed("48;2;" .. FormatRgb(text, red, green, blue), "49m")
end

function AnsiFormat.Bold(text : string) : string
	return EscapeClosed("1m" .. text, "22m")
end

function AnsiFormat.Faint(text : string) : string
	return EscapeClosed("2m" .. text, "22m")
end

function AnsiFormat.Italicize(text : string) : string
	return EscapeClosed("3m" .. text, "23m")
end

function AnsiFormat.Underline(text : string) : string
	return EscapeClosed("4m" .. text, "24m")
end

function AnsiFormat.ReverseColor(text : string) : string
	return EscapeClosed("7m" .. text, "27m")
end

function AnsiFormat.Conceal(text : string) : string
	return EscapeClosed("8m" .. text, "28m")
end

function AnsiFormat.Strike(text : string) : string
	return EscapeClosed("9m" .. text, "29m")
end

function AnsiFormat.UseAlternateFont(font : number, text : string) : string
	const ResolvedFont = if IsIntegerInRange(font, 11, 19) then font .. "m" else "10m"

	return EscapeClosed(ResolvedFont .. text, "10m")
end

function AnsiFormat.DoubleUnderline(text : string) : string
	return EscapeClosed("21m" .. text, "24m")
end

function AnsiFormat.Overline(text : string) : string
	return EscapeClosed("53m" .. text, "55m")
end

function AnsiFormat.MoveCursorUp(count : number?) : string
	return Escape((count or 1) .. "A")
end

function AnsiFormat.MoveCursorDown(count : number?) : string
	return Escape((count or 1) .. "B")
end

function AnsiFormat.MoveCursorForward(count : number?) : string
	return Escape((count or 1) .. "C")
end

function AnsiFormat.MoveCursorBack(count : number?) : string
	return Escape((count or 1) .. "D")
end

function AnsiFormat.MoveCursorToNextLine(count : number?) : string
	return Escape((count or 1) .. "E")
end

function AnsiFormat.MoveCursorToPreviousLine(count : number?) : string
	return Escape((count or 1) .. "F")
end

function AnsiFormat.MoveCursorToColumn(column : number?) : string
	return Escape((column or 1) .. "G")
end

function AnsiFormat.MoveCursorTo(row : number?, column : number?) : string
	return Escape(`{row or 1};{column or 1}H`)
end

function AnsiFormat.MoveCursorToXY(x : number?, y : number?) : string
	return Escape(`{y or 1};{x or 1}H`)
end

function AnsiFormat.EraseDisplay(mode : (number | keyof<typeof(ERASE_MODES)>)?) : string
	return Escape(ResolveEraseMode(mode, 3) .. "J")
end

function AnsiFormat.EraseLine(mode : (number | keyof<typeof(ERASE_MODES)>)?) : string
	return Escape(ResolveEraseMode(mode, 2) .. "K")
end

function AnsiFormat.ScrollUp(count : number?) : string
	return Escape((count or 1) .. "S")
end

function AnsiFormat.ScrollDown(count : number?) : string
	return Escape((count or 1) .. "T")
end

return AnsiFormat
