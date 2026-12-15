-- Constants
const COLORS = {
	Keyword = "#ff79c6",
	String = "#f1fa8c",
	Number = "#bd93f9",
	Comment = "#6272a4",
	Call = "#50fa7b",
}

const KEYWORDS = {
	["and"] = true,
	["const"] = true,
	["do"] = true,
	["else"] = true,
	["elseif"] = true,
	["end"] = true,
	["false"] = true,
	["for"] = true,
	["function"] = true,
	["if"] = true,
	["in"] = true,
	["local"] = true,
	["nil"] = true,
	["not"] = true,
	["or"] = true,
	["return"] = true,
	["then"] = true,
	["true"] = true,
	["while"] = true,
}

const TOKEN_PATTERNS = {
	{"^%-%-[^\n]*", "Comment"},
	{'^"[^"\n]*"?', "String"},
	{"^`[^`]*`?", "String"},
	{"^%d+%.?%d*", "Number"},
	{"^[%a_][%w_]*", "Word"},
	{"^%s+", "Text"},
	{"^.", "Text"},
}

local function EscapeRichText(text : string)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function GetWordKind(source : string, word : string, nextIndex : number)
	if KEYWORDS[word] then
		return "Keyword"
	end

	if source:match("^%s*[%(\"{]", nextIndex) then
		return "Call"
	end

	return "Text"
end

-- Turns Luau source into RichText with Dracula colors, matching the website's code blocks. Plain text takes the label's TextColor3
return function(source : string)
	local Source = source:gsub("\t", "    ")
	local Output = {}
	local Index = 1

	while Index <= #Source do
		for _, tokenPattern in TOKEN_PATTERNS do
			local Token = Source:match(tokenPattern[1], Index)

			if Token == nil then
				continue
			end

			local NextIndex = Index + #Token
			local Kind = if tokenPattern[2] == "Word" then GetWordKind(Source, Token, NextIndex) else tokenPattern[2]

			local Text = EscapeRichText(Token)

			table.insert(Output, if Kind == "Text" then Text else `<font color="{COLORS[Kind]}">{Text}</font>`)
			Index = NextIndex

			break
		end
	end

	return table.concat(Output)
end
