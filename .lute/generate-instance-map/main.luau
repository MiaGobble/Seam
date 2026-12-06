--[[
	generate-instance-map's command-line entry: parses arguments, loads the API dump and writes the module.

	`Run` returns an exit code instead of exiting, so tests can drive the whole tool.
]]

const Main = {}

-- Constants
const TOOL_NAME = "generate-instance-map"
const TRACKER_REPOSITORY = "MaximumADHD/Roblox-Client-Tracker"
const DUMP_URL = `https://raw.githubusercontent.com/{TRACKER_REPOSITORY}/roblox/API-Dump.json`
const GITHUB_HEADERS : {[string] : string} = {
	["User-Agent"] = TOOL_NAME,
	Accept = "application/vnd.github+json",
}
const FAILURE = 1
const USAGE_ERROR = 2

const DESCRIPTION = `Generates a Luau module exporting a 'Classes' type mapping Roblox Instance class names to their\n\z
	respective types, and a 'ClassNames' union of the names, from the Roblox-Client-Tracker API dump (requires an\n\z
	Internet connection unless --dump is given):\n\z
	{DUMP_URL}\n\z
	\n\z
	The tracker's latest dump can be ahead of the Roblox Studio release, and types it adds would be unknown to\n\z
	Studio. Use --roblox-version to generate from the dump of the version you target.`

const SAFE_PATTERN = "^[%w@%%_+=:,./-]+$" -- Characters that never need quoting in POSIX shells (sh, bash, zsh)

-- Imports
const fs = require("@std/fs")
const json = require("@std/json")
const net = require("@std/net")

const AnsiFormat = require("./lib/ansiFormat")
const Cli = require("./lib/cli")
const Dump = require("./dump")
const Output = require("./output")
const Render = require("./render")

-- Types extended
export type Dependencies = {
	Output : Output.Output,
	Fetch : (url : string, headers : {[string] : string}?) -> (string?, string?),
	ReadFile : (path : string) -> string,
	WriteFile : (path : string, contents : string) -> (),
}

Main.TOOL_NAME = TOOL_NAME
Main.DUMP_URL = DUMP_URL

const function CreateDefaultDependencies() : Dependencies
	return {
		Output = Output.CreateConsole(),
		Fetch = function(url : string, headers : {[string] : string}?) : (string?, string?)
			const Response = net.request(url, {headers = headers})
			if not Response.ok then
				return nil, `HTTP {Response.status} ({Response.body})`
			end

			return Response.body, nil
		end,
		ReadFile = fs.readFileToString,
		WriteFile = fs.writeStringToFile,
	}
end

const function BuildParser() : Cli.Parser
	const Parser = Cli.parser()
	Parser:add("help", "flag", {aliases = {"h"}, help = "Display this help message and exit."})
	Parser:add("output", "option", {aliases = {"o"}, help = "Where to write the module. Omit to use stdout."})
	Parser:add("class", "option", {aliases = {"c"}, help = "Only include these classes (Name[,Name...])."})
	Parser:add("superclass", "option", {
		aliases = {"s"},
		help = "Only include these classes and their subclasses (Name[,Name...]).",
	})
	Parser:add("tags", "option", {
		aliases = {"t"},
		help = "Filter classes with these tags (Tag[,Tag...], prefix ! to negate).",
	})
	Parser:add("properties", "flag", {
		aliases = {"p"},
		help = "Also export a 'Properties' type mapping each class name to a table of the properties a script can set.",
	})
	Parser:add("property-wrapper", "option", {
		aliases = {"w"},
		help = "Wrap each property's type in this Luau type, written in terms of 'T'. Implies --properties.",
	})
	Parser:add("roblox-version", "option", {
		aliases = {"r"},
		help = "Fetch the API dump of this Roblox version (e.g. 0.746 or 0.746.0.7461269) instead of the latest.",
	})
	Parser:add("dump", "option", {aliases = {"d"}, help = "Read the API dump from this file instead of fetching it."})
	Parser:add("verbose", "flag", {aliases = {"v"}, help = "Verbose debug message output."})

	return Parser
end

const function FormatHelp(parser : Cli.Parser) : string
	return table.concat({
		AnsiFormat.ColorForeground(TOOL_NAME, "Bright Green"),
		"",
		DESCRIPTION,
		"",
		parser:usage(`lute [run] {TOOL_NAME}`),
		"",
		parser:help(),
	}, "\n")
end

const function SplitByComma(value : string?) : {string}?
	if value == nil then
		return nil
	end

	const Parts : {string} = {}
	for part in string.gmatch(value, "[^,]+") do
		table.insert(Parts, part)
	end

	return Parts
end

const function ParseTags(value : string?) : {Dump.TagFilter}?
	const RawTags = SplitByComma(value)
	if RawTags == nil then
		return nil
	end

	const Tags : {Dump.TagFilter} = {}
	for _, tag in RawTags do
		const IsNegated = string.sub(tag, 1, 1) == "!"
		table.insert(Tags, {Value = if IsNegated then string.sub(tag, 2) else tag, IsNegated = IsNegated})
	end

	return Tags
end

const function QuoteArgument(argument : string) : string
	if argument == "" then
		return "''"
	elseif string.match(argument, SAFE_PATTERN) then
		return argument
	end

	return "'" .. string.gsub(argument, "'", "'\\''") .. "'" -- Wrap in single quotes; turn each embedded ' into '\''
end

--[=[
	Finds the URL of the API dump for a Roblox version, or for the newest version starting with `version`.

	@param version string -- A full Roblox version, or a prefix of one
	@param dependencies Dependencies -- Used to search the tracker's commits
	@return string? -- The URL, or nil if it couldn't be found
	@return string? -- The full version, or an error message
]=]
const function ResolveVersionedDumpUrl(version : string, dependencies : Dependencies) : (string?, string?)
	if not string.match(version, "^%d+[%d.]*$") then
		return nil, `'{version}' isn't a Roblox version (expected e.g. 0.746 or 0.746.0.7461269)`
	end

	-- The tracker commits each Roblox version's API dump as "<version> (JSON)"
	const SearchUrl = `https://api.github.com/search/commits?q=repo:{TRACKER_REPOSITORY}+%22{version}%22+%22(JSON)%22`
	const Body, FetchError = dependencies.Fetch(SearchUrl, GITHUB_HEADERS)
	if not Body then
		return nil, `Failed to search the tracker's commits for version {version}: {FetchError}`
	end

	const DidDecode, Decoded = pcall(json.deserialize, Body)
	const Items : any = if DidDecode and type(Decoded) == "table" then (Decoded :: any).items else nil
	if type(Items) ~= "table" then
		return nil, `Unexpected response when searching for version {version}`
	end

	-- A prefix like "0.746" can match several builds; take the newest
	local BestSha, BestVersion, BestDate = nil :: string?, nil :: string?, ""
	for _, item in Items do
		const Commit = if type(item) == "table" then item.commit else nil
		const Message = if type(Commit) == "table" then Commit.message else nil
		const Sha = if type(item) == "table" then item.sha else nil
		if type(Message) ~= "string" or type(Sha) ~= "string" then
			continue
		end

		const MatchedVersion = string.match(Message, "^([%d.]+) %(JSON%)$")
		if MatchedVersion == nil or (MatchedVersion ~= version and string.sub(MatchedVersion, 1, #version + 1) ~= `{version}.`) then
			continue
		end

		const Committer = Commit.committer
		const Date = if type(Committer) == "table" and type(Committer.date) == "string" then Committer.date else ""
		if BestSha == nil or Date > BestDate then
			BestSha, BestVersion, BestDate = Sha, MatchedVersion, Date
		end
	end

	if BestSha == nil then
		return nil, `No API dump found for Roblox version {version}`
	end

	return `https://raw.githubusercontent.com/{TRACKER_REPOSITORY}/{BestSha}/API-Dump.json`, BestVersion
end

--[=[
	Loads and checks the API dump: from `path` when given, otherwise from the network, for `version` when given.

	@param path string? -- A file to read the dump from
	@param version string? -- The Roblox version to fetch the dump of, when there's no `path`
	@param dependencies Dependencies -- Used to read and fetch the dump, and to print progress
	@param isVerbose boolean -- Whether to print progress
	@return Dump.ApiDump? -- The dump, or nil if it couldn't be loaded
	@return string? -- The error message when it couldn't
]=]
const function LoadDump(path : string?, version : string?, dependencies : Dependencies, isVerbose : boolean) : (Dump.ApiDump?, string?)
	local Body : string
	if path then
		if isVerbose then
			dependencies.Output.Verbose(`Reading API dump from {path}`)
		end

		const DidRead, Result = pcall(dependencies.ReadFile, path)
		if not DidRead then
			return nil, `Failed to read the API dump from {path}: {Result}`
		end
		Body = Result
	else
		local Url = DUMP_URL
		if version then
			const VersionedUrl, ResolvedVersion = ResolveVersionedDumpUrl(version, dependencies)
			if not VersionedUrl then
				return nil, ResolvedVersion
			end
			Url = VersionedUrl

			if isVerbose then
				dependencies.Output.Verbose(`Using the API dump of Roblox {ResolvedVersion}`)
			end
		end

		if isVerbose then
			dependencies.Output.Verbose(`Fetching API dump from {Url}`)
		end

		const Fetched, FetchError = dependencies.Fetch(Url)
		if not Fetched then
			return nil, `Failed to fetch the API dump: {FetchError}`
		end
		Body = Fetched
	end

	const DidDecode, Decoded = pcall(json.deserialize, Body)
	if not DidDecode then
		return nil, `The API dump isn't valid JSON: {Decoded}`
	end

	const Parsed, ParseError = Dump.Parse(Decoded)
	if not Parsed then
		return nil, `Unexpected API dump format: {ParseError}`
	end

	return Parsed, nil
end

--[=[
	Formats the command line as it would be typed into a POSIX shell, for the generated module's header.

	@param arguments {string} -- The command-line arguments, without the program name
	@return string -- The command line
]=]
function Main.FormatCommand(arguments : {string}) : string
	const Parts = {TOOL_NAME}
	for _, argument in arguments do
		table.insert(Parts, QuoteArgument(argument))
	end

	return table.concat(Parts, " ")
end

--[=[
	Runs the tool.

	@param arguments {string} -- The command-line arguments, without the program name
	@param overrides Dependencies? -- Replacements for the default dependencies, for tests
	@return number -- The exit code
]=]
function Main.Run(arguments : {string}, overrides : Dependencies?) : number
	const Dependencies = overrides or CreateDefaultDependencies()
	const Parser = BuildParser()

	const DidParse, ParseError = pcall(Parser.parse, Parser, arguments)
	if not DidParse then
		Dependencies.Output.Error(`{ParseError}`)
		Dependencies.Output.Plain(Parser:usage(`lute [run] {TOOL_NAME}`))
		return USAGE_ERROR
	end

	if Parser:has("help") then
		Dependencies.Output.Plain(FormatHelp(Parser))
		return 0
	end

	const IsVerbose = Parser:has("verbose")
	const PropertyWrapper = Parser:get("property-wrapper")
	const Filter : Dump.ClassFilter = {
		Classes = SplitByComma(Parser:get("class")),
		Superclasses = SplitByComma(Parser:get("superclass")),
		Tags = ParseTags(Parser:get("tags")),
	}

	const DumpPath, RobloxVersion = Parser:get("dump"), Parser:get("roblox-version")
	if DumpPath and RobloxVersion then
		Dependencies.Output.Error("--dump and --roblox-version can't be used together")
		return USAGE_ERROR
	end

	const ApiDump, LoadError = LoadDump(DumpPath, RobloxVersion, Dependencies, IsVerbose)
	if not ApiDump then
		Dependencies.Output.Error(LoadError :: string)
		return FAILURE
	end

	const ClassIndex = Dump.IndexClasses(ApiDump)
	for _, name in Dump.FindUnknownClasses(ClassIndex, Filter) do
		Dependencies.Output.Warn(`Unknown class '{name}' (not in dump)`)
	end

	const ClassNames = Dump.SelectClasses(ClassIndex, Filter)
	const Source, Warnings = Render.RenderModule({
		Command = Main.FormatCommand(arguments),
		ClassNames = ClassNames,
		ClassIndex = ClassIndex,
		IncludesProperties = Parser:has("properties") or PropertyWrapper ~= nil,
		PropertyWrapper = PropertyWrapper,
	})

	for _, warning in Warnings do
		Dependencies.Output.Warn(warning)
	end

	const OutputPath = Parser:get("output")
	if OutputPath then
		if IsVerbose then
			Dependencies.Output.Verbose(`Writing module with {#ClassNames} classes to {OutputPath}`)
		end

		const DidWrite, WriteError = pcall(Dependencies.WriteFile, OutputPath, Source)
		if not DidWrite then
			Dependencies.Output.Error(`Failed to write {OutputPath}: {WriteError}`)
			return FAILURE
		end
	else
		Dependencies.Output.Plain(Source)
	end

	return 0
end

return Main
