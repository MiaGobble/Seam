--[[
	lute test .lute/generate-instance-map/tests/main.test.luau

	The command-line entry (main.luau): help, usage errors and exit codes, reading the dump from a file or the
	network, and resolving --roblox-version through the tracker's commits. Network and file access are faked.
]]

-- Types
type RunResult = {
	Code : number,
	Text : string,
	Written : {[string] : string},
	Requested : {string},
}

-- Constants
const FIXTURE = ".lute/generate-instance-map/tests/fixtures/apiDump.json" -- Relative to the repository root, where tests run from

-- Imports
const fs = require("@std/fs")
const json = require("@std/json")
const test = require("@std/test")

const Main = require("../main")
const Output = require("../output")

--[=[
	Runs the tool with fake dependencies.

	@param arguments {string} -- The command-line arguments
	@param responses {[string] : string}? -- Response bodies by URL prefix; unmatched URLs fail
	@return RunResult -- The exit code, captured output, written files and requested URLs
]=]
const function RunTool(arguments : {string}, responses : {[string] : string}?) : RunResult
	const CapturedOutput, Lines = Output.CreateCapture()
	const Written : {[string] : string} = {}
	const Requested : {string} = {}
	const Code = Main.Run(arguments, {
		Output = CapturedOutput,
		Fetch = function(url : string) : (string?, string?)
			table.insert(Requested, url)
			for prefix, body in responses or {} do
				if string.sub(url, 1, #prefix) == prefix then
					return body, nil
				end
			end

			return nil, "HTTP 404 (not found)"
		end,
		ReadFile = fs.readFileToString,
		WriteFile = function(path : string, contents : string)
			Written[path] = contents
		end,
	})

	return {Code = Code, Text = table.concat(Lines, "\n"), Written = Written, Requested = Requested}
end

const function EncodeCommitSearch(items : {{Sha : string, Message : string, Date : string}}) : string
	const Encoded = {}
	for _, item in items do
		table.insert(Encoded, {sha = item.Sha, commit = {message = item.Message, committer = {date = item.Date}}})
	end

	return json.serialize({items = Encoded} :: any)
end

test.suite("main", function(suite)
	suite:case("prints help", function(assert)
		for _, arguments in {{"--help"}, {"-h"}} do
			const Result = RunTool(arguments)
			assert.eq(Result.Code, 0)
			assert.strContains(Result.Text, "Usage: lute [run] generate-instance-map [options]")
			assert.strContains(Result.Text, "--roblox-version (-r)")
		end
	end)

	suite:case("reports unknown arguments as usage errors", function(assert)
		const Result = RunTool({"--nope"})
		assert.eq(Result.Code, 2)
		assert.strContains(Result.Text, "Unknown argument: nope")
	end)

	suite:case("rejects --dump with --roblox-version", function(assert)
		const Result = RunTool({"-d", FIXTURE, "-r", "0.746"})
		assert.eq(Result.Code, 2)
		assert.strContains(Result.Text, "can't be used together")
	end)

	suite:case("writes the module from a dump file, recording the command", function(assert)
		const Result = RunTool({"-d", FIXTURE, "-t", "!NotCreatable", "-o", "out.luau"})
		assert.eq(Result.Code, 0)
		const Source = Result.Written["out.luau"]
		assert.strContains(Source, `generate-instance-map -d {FIXTURE} -t '!NotCreatable' -o out.luau`)
		assert.strContains(Source, '\t["Frame"]: Frame,')
		assert.eq(string.find(Source, "Workspace", 1, true), nil)
	end)

	suite:case("prints the module without --output", function(assert)
		const Result = RunTool({"-d", FIXTURE, "-c", "Frame", "-w", "T | {Value: any}"})
		assert.eq(Result.Code, 0)
		assert.strContains(Result.Text, "Plain: --[[")
		assert.strContains(Result.Text, "export type Property<T> = T | {Value: any}")
	end)

	suite:case("warns about unknown classes and fallback types", function(assert)
		const Result = RunTool({"-d", FIXTURE, "-c", "TextLabel,Nope", "-p"})
		assert.eq(Result.Code, 0)
		assert.strContains(Result.Text, "Warn: Unknown class 'Nope' (not in dump)")
		assert.strContains(Result.Text, "Warn: TextLabel.Mystery has unknown type DataType:Mystery, using any")
	end)

	suite:case("fails when the dump can't be read or parsed", function(assert)
		assert.eq(RunTool({"-d", "missing.json"}).Code, 1)

		const NotJson = RunTool({}, {[Main.DUMP_URL] = "<html>"})
		assert.eq(NotJson.Code, 1)
		assert.strContains(NotJson.Text, "isn't valid JSON")

		const Offline = RunTool({})
		assert.eq(Offline.Code, 1)
		assert.strContains(Offline.Text, "Failed to fetch the API dump: HTTP 404")
	end)

	suite:case("fetches the latest dump by default", function(assert)
		const Result = RunTool({"-c", "Frame"}, {[Main.DUMP_URL] = fs.readFileToString(FIXTURE)})
		assert.eq(Result.Code, 0)
		assert.eq(Result.Requested[1], Main.DUMP_URL)
	end)

	suite:case("resolves --roblox-version to the newest matching build", function(assert)
		const Search = EncodeCommitSearch({
			{Sha = "aaa", Message = "0.746.0.7450001 (JSON)", Date = "2026-11-01T00:00:00Z"},
			{Sha = "bbb", Message = "0.746.0.7461269 (JSON)", Date = "2026-11-10T00:00:00Z"},
			{Sha = "ccc", Message = "0.7460.0.1 (JSON)", Date = "2026-11-20T00:00:00Z"},
			{Sha = "ddd", Message = "0.746.0.7461269 (CSV)", Date = "2026-11-21T00:00:00Z"},
		})
		const Result = RunTool({"-r", "0.746", "-v", "-c", "Frame"}, {
			["https://api.github.com/search/commits"] = Search,
			["https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/bbb/"] = fs.readFileToString(FIXTURE),
		})
		assert.eq(Result.Code, 0)
		assert.strContains(Result.Text, "Using the API dump of Roblox 0.746.0.7461269")
		assert.strContains(Result.Requested[2], "/bbb/API-Dump.json")
	end)

	suite:case("fails for versions that aren't found or aren't versions", function(assert)
		const Missing = RunTool({"-r", "0.999"}, {["https://api.github.com/"] = EncodeCommitSearch({})})
		assert.eq(Missing.Code, 1)
		assert.strContains(Missing.Text, "No API dump found for Roblox version 0.999")

		const Invalid = RunTool({"-r", "latest"})
		assert.eq(Invalid.Code, 1)
		assert.strContains(Invalid.Text, "isn't a Roblox version")
		assert.eq(#Invalid.Requested, 0)
	end)
end)
